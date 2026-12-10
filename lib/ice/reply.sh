stun_reply() ( stun_reply_exec "$@"; )
stun_reply_mac() {
 ICE_OWNER=$$;export ICE_OWNER LIB_DIR
 exec 6<&0
 /bin/sh -c '. "$LIB_DIR/ice/packet.sh";crypto_open "$ICE_OWNER" stun-reply;ice_mac_packet "$@" -f "$LIB_DIR/ice/packet.awk"' stun-reply "$1" sha1 text "$2" <&6 &stun_mac_job=$!
 wait "$stun_mac_job"
}
stun_reply_exec() {
 set -eu
 [ "$#" -eq 4 ]||exit 1
 case $1 in ''|*[!A-Za-z0-9+/:]*) exit 1;;esac
 case $2 in ''|*[!A-Za-z0-9+/]*) exit 1;;esac
 LC_ALL=C;export LC_ALL
 work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-stun-reply.XXXXXXXX")||exit 1
 trap 'rm -rf "$work"' 0
 trap 'exit 130' INT
 trap 'exit 143' TERM HUP
 dd bs=1 count=4097 >"$work/packet" 2>/dev/null||exit 1
 [ "$(wc -c <"$work/packet")" -le 4096 ]||exit 1
 stun_reply_mac auth "$2" <"$work/packet" >"$work/accepted"||exit 1
 od -An -v -tu1 "$work/accepted" >"$work/bytes"||exit 1
 awk -v username="$1" -v ip="$3" -v port="$4" -f "$LIB_DIR/core/bytes.awk" \
  -f "$LIB_DIR/ice/stun.awk" -f "$LIB_DIR/ice/reply.awk" "$work/bytes" >"$work/unsigned"||exit 1
 stun_reply_mac seal "$2" <"$work/unsigned"
}
