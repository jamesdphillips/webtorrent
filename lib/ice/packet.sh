. "$LIB_DIR/core/children.sh"
ice_auth() ( ice_filter auth "$@"; )
ice_seal() ( ice_filter seal "$@"; )
ice_filter() {
	ICE_OWNER=$$;export ICE_OWNER LIB_DIR
	exec /bin/sh -c '. "$LIB_DIR/ice/packet.sh";ice_crypto_exec "$@"' ice-crypto "$@"
}
ice_stop() {
	[ -z "$1" ] || { kill -KILL "$1" 2>/dev/null || :;wait "$1" 2>/dev/null || :; }
}
ice_io() {
	"$@" <&6 & job=$!
	echo "$job" > job || return 1
	code=0;wait "$job" || code=$?
	: > job || return 1
	job=
	return "$code"
}
ice_crypto_exec() {
	trap - 0
	[ "$#" -eq 2 ] || exit 1
	LC_ALL=C;export LC_ALL
	case $1 in auth|seal) ;; *) exit 1 ;; esac
	case $2 in ''|*[!A-Za-z0-9+/]*) exit 1 ;; esac
	[ "${#2}" -ge 22 ] && [ "${#2}" -le 256 ] || exit 1
	tree=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-ice-crypto.XXXXXXXX") || exit 1
	job=;guard=;parent_guard=;keeper=
	trap 'stop_children "$keeper" "$guard" "$parent_guard";ice_stop "$job";rm -rf "$tree"' 0
	trap 'exit 143' INT HUP TERM
	owner=${ICE_OWNER-$PPID}
	[ "$owner" -gt 1 ] && [ "$PPID" -gt 1 ] || exit 1
	watch_parent "$owner" "$$" & guard=$!
	if [ "$owner" != "$PPID" ];then watch_parent "$PPID" "$$" & parent_guard=$!;fi
	CDPATH= cd "$tree" || exit 1
	tree=$PWD
	exec 6<&0
	: > job || exit 1
	(watch_parent "$$" "$guard" "$parent_guard";ice_stop "$(cat job)";rm -rf "$tree") & keeper=$!
	ice_io dd bs=1 count=65553 > packet 2>/dev/null || exit 1
	[ "$(wc -c < packet)" -le 65552 ] || exit 1
	ice_io od -An -v -tu1 packet > bytes || exit 1
	phase=$1;[ "$1" = auth ] || phase=build
	ice_io awk -v mode="$phase" -v expected=expected -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/ice/stun.awk" -f "$LIB_DIR/ice/packet.awk" bytes > input || exit 1
	ice_io openssl dgst -sha1 -hmac "$2" -binary input > mac || exit 1
	if [ "$1" = auth ];then
		ice_io od -An -v -tu1 expected mac > compare || exit 1
		ice_io awk '{for(i=1;i<=NF;i++){n++;if(n<=20)e[n]=$i;else different+=($i!=e[n-20])}}END{exit !(n==40&&different==0)}' compare || exit 1
		ice_io cat packet
	else
		ice_io od -An -v -tu1 mac > mac.bytes || exit 1
		ice_io awk -v mode=seal -v mac_file=mac.bytes -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/ice/stun.awk" -f "$LIB_DIR/ice/packet.awk" bytes
	fi
}
