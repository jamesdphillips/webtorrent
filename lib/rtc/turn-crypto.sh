turn_crypto() (
	TURN_OWNER=$$;export TURN_OWNER LIB_DIR ICE_ROOT
	exec /bin/sh -c '. "$ICE_ROOT/turn-crypto.sh";turn_crypto_exec "$@"' turn-crypto "$@"
)
turn_crypto_exec() {
	set -eu
	[ "$#" -ge 2 ]&&[ "$#" -le 3 ]||exit 1
	case $1 in auth|seal) ;;*) exit 1;;esac
	case $2 in ''|*[!a-f0-9]*) exit 1;;esac
	[ "${#2}" -eq 32 ]||[ "${#2}" -eq 64 ]||exit 1
	algorithm=${3-sha1}
	case $algorithm in sha1|sha256) ;;*) exit 1;;esac
	. "$LIB_DIR/ice/packet.sh"
	crypto_open "${TURN_OWNER-$PPID}" turn-crypto
	ice_mac_packet "$1" "$algorithm" hex "$2" -f "$ICE_ROOT/turn-layout.awk" -f "$ICE_ROOT/turn-auth.awk"
}
