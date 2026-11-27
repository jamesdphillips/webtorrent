. "$ICE_ROOT/browser-proxy.sh"
. "$ICE_ROOT/channel.sh"
. "$ICE_ROOT/channel-app-command.sh"
. "$ICE_ROOT/browser-server.sh"
. "$ICE_ROOT/browser-drain.sh"
browser_dtls_open() {
    if [ "${CHANNEL_APP_MODE-general}" = general ];then
        mkdir "$root/commands" "$root/responses";application_request=0
    fi
    printf '%s\n' "$1" > "$root/dtls-base"
    ice_route "$2" "$root/dtls-remote"
    awk '/^a=fingerprint:sha-256 /{
        gsub(/[:\r]/,"",$2);if(length($2)!=64||$2~/[^0-9A-F]/)exit 1
        for(i=1;i<=64;i+=2){n=0;for(j=i;j<i+2;j++)n=n*16+index("0123456789ABCDEF",substr($2,j,1))-1;printf "%c",n}exit
    }' "${remote_sdp-$root/offer.sdp}" > "$root/fingerprint"
    [ "$(wc -c < "$root/fingerprint")" -eq 32 ]
    openssl pkcs12 -export -inkey "$root/key.pem" -in "$root/cert.pem" -passout pass:probe -out "$root/identity.p12"
    BROWSER_STUN_ENDPOINTS= ICE_REQUIRE_CONSENT=no "${peer_shell-dash}" "$ICE_ROOT/base-worker.sh" "$root/proxy" 127.0.0.1 0 proxy "$$" "$udp_binary" proxy > "$root/proxy.log" 2>&1 5>&- 6>&- & proxy=$!
    jobs="$jobs $proxy";tries=0
    until [ -f "$root/proxy/ready" ];do tries=$((tries+1));[ "$tries" -lt 500 ];kill -0 "$proxy";sleep .01;done
    port=$(awk -F: '{print $3}' "$root/proxy/endpoint")
    mkfifo "$root/app.in";exec 6<>"$root/app.in"
    set -- 127.0.0.1 "$port" dtls_configure dtls_verify dtls_state dtls_receive probe
    if [ "${CHANNEL_DTLS_CLIENT-yes}" = no ];then
        set -- - 0 dtls_configure dtls_verify dtls_state dtls_receive probe 127.0.0.1 0
    fi
    if [ "${CHANNEL_WAIT_DTLS-no}" = yes ];then set -- "$@" +;fi
    "$root/client" "$@" \
        < "$root/app.in" > "$root/app.out" 3< "$root/identity.p12" 4< "$root/fingerprint" 5>"$root/dtls-info" 6>&- & client=$!
    (exec 5>&- 6>&-;watch_parent "$$" "$client") & dtls_guard=$!
    [ "${CHANNEL_DTLS_CLIENT-yes}" != no ] || browser_server_bind
    channel= channel_guard=
    [ "${CHANNEL_WAIT_DTLS-no}" = yes ] || channel_open
    printf '%s\n' "$client" "$dtls_guard" "$proxy" "$channel" "$channel_guard" > "$root/dtls-actors"
    probe_signal=$root
    : > "$root/dtls-started"
}
browser_dtls_in() {
    read -r dtls_base < "$root/dtls-base"
    [ "$1" = "$dtls_base" ] && [ -f "$root/proxy-peer" ] || return 0
    udp_same_peer "$udp_dir/from" "$root/dtls-remote" || return 0
    first=$(od -An -N1 -tu1 "$udp_dir/body")
    [ "$first" -ge 20 ] && [ "$first" -le 63 ] || return 0
    [ -f "$root/dtls-in-first" ] || cp "$udp_dir/body" "$root/dtls-in-first"
    browser_proxy_send "$root/proxy-peer" "$udp_dir/body"
}
browser_dtls_update() {
    read -r dtls_base < "$root/dtls-base"
    ice_route "$2" "$root/dtls-next"
    if [ "$1" != "$dtls_base" ] || ! cmp -s "$root/dtls-next" "$root/dtls-remote";then
        mv "$root/dtls-next" "$root/dtls-remote"
        printf '%s\n' "$1" > "$root/dtls-base"
        printf '%s %s\n' "$1" "$2" >> "$root/path-updates"
    else rm "$root/dtls-next";fi
}
browser_dtls_tick() {
    if ! kill -0 "$client" 2>/dev/null;then
        result=0;wait "$client" || result=$?;client=
        printf '%s\n' "$result" > "$root/client.status";return 1
    fi
    browser_proxy_tick
    if [ -z "$channel" ];then
        [ "$(wc -c <"$root/app.out")" -ge 4 ] || return 0
        marker=$(dd if="$root/app.out" bs=4 count=1 2>/dev/null | od -An -v -tx1 | tr -d ' \n')
        [ "$marker" = ffffffff ] || return 1
        channel_open
        channel_offset=4
        printf '%s\n' "$(transport_now "$udp_binary")" >"$root/dtls-ready"
        printf '%s\n' "$client" "$dtls_guard" "$proxy" "$channel" "$channel_guard" >"$root/dtls-actors"
    fi
    channel_tick
    if [ "${CHANNEL_APP_MODE-general}" = general ];then
        channel_application_step
        if [ ! -f "$root/channel-established" ] && awk '$7=="ESTABLISHED"{ok=1}END{exit !ok}' "$root/channel.stats";then : > "$root/channel-established";fi
        browser_dtls_drain
    fi
}
