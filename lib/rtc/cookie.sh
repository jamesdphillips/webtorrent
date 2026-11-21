. "$LIB_DIR/ice/packet.sh"
assoc_cookie_seal() ( assoc_cookie_filter seal "$@"; )
assoc_cookie_auth() ( assoc_cookie_filter auth "$@"; )
assoc_cookie_filter() {
    COOKIE_OWNER=$$;export COOKIE_OWNER LIB_DIR ICE_ROOT
    exec /bin/sh -c '. "$ICE_ROOT/cookie.sh";assoc_cookie_exec "$@"' cookie-crypto "$@"
}
assoc_cookie_exec() {
    trap - 0
    [ "$#" -eq 2 ] || exit 1
    case $1 in auth) limit=85;wanted=84 ;; seal) limit=53;wanted=52 ;; *) exit 1 ;; esac
    case $2 in *[!0-9a-f]*) exit 1 ;; esac
    [ "${#2}" -eq 64 ] || exit 1
    crypto_open "${COOKIE_OWNER-$PPID}" sctp-cookie
    ice_io dd bs=1 count="$limit" > packet 2>/dev/null || exit 1
    [ "$(wc -c < packet)" -eq "$wanted" ] || exit 1
    ice_io dd if=packet bs=1 count=52 > body 2>/dev/null || exit 1
    ice_io openssl dgst -sha256 -hmac "$2" -binary body > mac || exit 1
    [ "$(wc -c < mac)" -eq 32 ] || exit 1
    if [ "$1" = auth ];then
        ice_io dd if=packet bs=1 skip=52 > expected 2>/dev/null || exit 1
        ice_io od -An -v -tu1 expected mac > compare || exit 1
        ice_io awk '{for(i=1;i<=NF;i++){n++;if(n<=32)e[n]=$i;else different+=($i!=e[n-32])}}END{exit !(n==64&&different==0)}' compare || exit 1
        ice_io cat body
    else ice_io cat body mac;fi
}
