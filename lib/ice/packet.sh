. "$LIB_DIR/core/crypto-job.sh"
ice_auth() ( ice_filter auth "$@"; )
ice_seal() ( ice_filter seal "$@"; )
ice_filter() {
	ICE_OWNER=$$;export ICE_OWNER LIB_DIR
	exec /bin/sh -c '. "$LIB_DIR/ice/packet.sh";ice_crypto_exec "$@"' ice-crypto "$@"
}
ice_crypto_exec() {
	trap - 0
	[ "$#" -eq 2 ]||exit 1
	LC_ALL=C;export LC_ALL
	case $1 in auth|seal) ;; *) exit 1 ;; esac
	case $2 in ''|*[!A-Za-z0-9+/]*) exit 1 ;; esac
	[ "${#2}" -ge 22 ]&&[ "${#2}" -le 256 ]||exit 1
	crypto_open "${ICE_OWNER-$PPID}" ice-crypto
	ice_mac_packet "$1" sha1 text "$2" -f "$LIB_DIR/ice/packet.awk"
}
# ICE and TURN share STUN framing; their callers retain key/codec policy.
ice_mac_packet() {
 mode=$1;algorithm=$2;key_mode=$3;key=$4;shift 4
 case $algorithm in sha1)digest_size=20;;sha256)digest_size=32;;*)exit 1;;esac
 ice_io dd bs=1 count=65553 >packet 2>/dev/null||exit 1
 [ "$(wc -c <packet)" -le 65552 ]||exit 1
 ice_io od -An -v -tu1 packet >bytes||exit 1
 phase=$mode;[ "$mode" = auth ]||phase=build
 ice_io awk -v mode="$phase" -v algorithm="$algorithm" -v expected=expected -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/ice/stun.awk" "$@" bytes >input||exit 1
 case $key_mode in
 text)ice_io openssl dgst "-$algorithm" -hmac "$key" -binary input >mac||exit 1;;
 hex)ice_io openssl dgst "-$algorithm" -mac HMAC -macopt "hexkey:$key" -binary input >mac||exit 1;;
 *)exit 1;;esac
 if [ "$mode" = auth ];then
  size=$(wc -c <expected)
  crypto_equal "$size" "$digest_size"||exit 1
  ice_io cat packet
 else
  ice_io od -An -v -tu1 mac >mac.bytes||exit 1
  ice_io awk -v mode=seal -v algorithm="$algorithm" -v mac_file=mac.bytes -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/ice/stun.awk" "$@" bytes
 fi
}
