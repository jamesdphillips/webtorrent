turn_crypto() (
    TURN_OWNER=$$;export TURN_OWNER LIB_DIR ICE_ROOT
    exec /bin/sh -c '. "$ICE_ROOT/turn-crypto.sh";turn_crypto_exec "$@"' turn-crypto "$@"
)
turn_crypto_exec() {
    set -eu
    [ "$#" -ge 2 ] && [ "$#" -le 3 ] || exit 1
    case $1 in auth|seal) ;;*) exit 1;;esac
    case $2 in ''|*[!a-f0-9]*) exit 1;;esac
    [ "${#2}" -eq 32 ] || [ "${#2}" -eq 64 ] || exit 1
    algorithm=${3-sha1}
    case $algorithm in sha1) digest_size=20;;sha256) digest_size=32;;*) exit 1;;esac
    . "$LIB_DIR/ice/packet.sh"
    crypto_open "${TURN_OWNER-$PPID}" turn-crypto
    ice_io dd bs=1 count=65553 >packet 2>/dev/null || exit 1
    [ "$(wc -c <packet)" -le 65552 ] || exit 1
    ice_io od -An -v -tu1 packet >bytes || exit 1
    phase=$1;[ "$1" = auth ] || phase=build
    ice_io awk -v mode="$phase" -v algorithm="$algorithm" -v expected=expected -f "$LIB_DIR/core/bytes.awk" \
        -f "$LIB_DIR/ice/stun.awk" -f "$ICE_ROOT/turn-layout.awk" -f "$ICE_ROOT/turn-auth.awk" bytes >input || exit 1
    ice_io openssl dgst "-$algorithm" -mac HMAC -macopt "hexkey:$2" -binary input >mac || exit 1
    if [ "$1" = auth ];then
        ice_io od -An -v -tu1 expected mac >compare || exit 1
        size=$(wc -c <expected)
        ice_io awk -v size="$size" -v digest="$digest_size" '{for(i=1;i<=NF;i++){n++;if(n<=size)e[n]=$i;else if(n<=2*size)different+=($i!=e[n-size])}}END{exit !(n==size+digest&&different==0)}' compare || exit 1
        ice_io cat packet
    else
        ice_io od -An -v -tu1 mac >mac.bytes || exit 1
        ice_io awk -v mode=seal -v algorithm="$algorithm" -v mac_file=mac.bytes -f "$LIB_DIR/core/bytes.awk" \
            -f "$LIB_DIR/ice/stun.awk" -f "$ICE_ROOT/turn-layout.awk" -f "$ICE_ROOT/turn-auth.awk" bytes
    fi
}
