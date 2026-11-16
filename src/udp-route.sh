set -eu
case ${1-}:$# in
    in:8|out:3) ;;
    *) printf 'Usage: udp-route in SEND LOCK DTLS USER PASS PEER_IP PEER_PORT | out SEND LOCK\n' >&2; exit 1 ;;
esac
LC_ALL=C
export LC_ALL
. "$SRC_DIR/../lib/frame.sh"
route_work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-route.XXXXXXXX")
trap 'rm -rf "$route_work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
while :; do
    status=0
    frame_read "$route_work" || status=$?
    case $status in 0) ;; 1) exit 0 ;; *) exit 2 ;; esac
    first=$(od -An -N1 -tu1 "$route_work/payload")
    if [ "$first" -ge 20 ] && [ "$first" -le 63 ]; then
        if [ "$1" = in ]; then
            cat "$route_work/header" "$route_work/payload" >"$4"
        else
            frame_send "$route_work" "$2" "$3"
        fi
    elif [ "$first" -le 3 ] && [ "$1" = in ]; then
        if dash "$SRC_DIR/../bin/stun-reply" "$5" "$6" "$7" "$8" \
            <"$route_work/payload" >"$route_work/reply"; then
            mv "$route_work/reply" "$route_work/payload"
            frame_wrap "$route_work"
            frame_send "$route_work" "$2" "$3"
        fi
    fi
done
