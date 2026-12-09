. "$LIB_DIR/core/children.sh"
ice_stop() {
	[ -z "$1" ]||{ kill -KILL "$1" 2>/dev/null||:;wait "$1" 2>/dev/null||:; }
}
ice_io() {
	"$@" <&6 & job=$!
	echo "$job" > job||return 1
	code=0;wait "$job"||code=$?
	: > job||return 1
	job=
	return "$code"
}
crypto_cleanup() {
	trap '' INT HUP TERM
	stop_children "$keeper" "$guard" "$parent_guard"
	ice_stop "$job";rm -rf "$tree"
}
crypto_open() {
	trap - 0
	LC_ALL=C;export LC_ALL
	[ "$1" -gt 1 ]&&[ "$PPID" -gt 1 ]||exit 1
	umask 077
	tree=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-$2.XXXXXXXX") || exit 1
	job= guard= parent_guard= keeper=
	trap crypto_cleanup 0
	trap 'exit 143' INT HUP TERM
	watch_parent "$1" "$$" & guard=$!
	if [ "$1" != "$PPID" ];then watch_parent "$PPID" "$$" & parent_guard=$!;fi
	CDPATH= cd "$tree"||exit 1
	tree=$PWD;exec 6<&0
	: > job||exit 1
	(trap - 0;watch_parent "$$" "$guard" "$parent_guard";ice_stop "$(cat job)";rm -rf "$tree") & keeper=$!
}
# Match the expected MAC to the digest prefix.
crypto_equal() {
	ice_io od -An -v -tu1 expected mac >compare||return 1
	ice_io awk -v size="$1" -v digest="$2" '{for(i=1;i<=NF;i++){n++;if(n<=size)e[n]=$i;else if(n<=2*size)different+=($i!=e[n-size])}}END{exit !(n==size+digest&&different==0)}' compare
}
