channel_cookie_io() (
    COOKIE_OWNER=$channel;export COOKIE_OWNER LIB_DIR ICE_ROOT
    exec "${peer_shell-dash}" -c '. "$ICE_ROOT/cookie.sh";assoc_cookie_exec "$@"' channel-cookie "$@"
)
channel_cookie_run() {
    channel_cookie_io "$@" < "$root/cookie.input" > "$root/cookie.result" & channel_crypto=$!
    printf '%s\n' "$channel_crypto" > "$root/channel.crypto" || return 1
    cookie_status=0;wait "$channel_crypto" || cookie_status=$?
    channel_crypto=
    : > "$root/channel.crypto" || return 1
    return "$cookie_status"
}
channel_event() {
    channel_command=$*
    while :;do
        rm -f "$root/channel.ready" "$root/cookie.request"
        printf '%s\n' "$channel_command" >&4
        channel_tries=0
        until [ -f "$root/channel.ready" ];do
            channel_tries=$((channel_tries+1));[ "$channel_tries" -lt 500 ];kill -0 "$channel";sleep .01
        done
        cat "$root/channel.out" >&6
        [ ! -f "$root/channel.closed" ] || return 1
        [ -f "$root/cookie.request" ] || break
        read -r cookie_mode < "$root/cookie.request"
        case $cookie_mode in seal|auth) ;; *) return 1 ;; esac
        if channel_cookie_run "$cookie_mode" "$channel_key";then
            cookie_kind=signed;[ "$cookie_mode" != auth ] || cookie_kind=verified
            channel_command="cookie-$cookie_kind $(transport_now "$udp_binary") $(ice_hex_file "$root/cookie.result")"
        else
            [ "$cookie_mode" = auth ] && kill -0 "$channel" || return 1
            channel_command="cookie-rejected $(transport_now "$udp_binary")"
            : > "$root/cookie-rejected"
        fi
    done
}
