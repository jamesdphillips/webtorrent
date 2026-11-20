. "$LIB_DIR/core/children.sh"
merkle_root() (
	export LIB_DIR
	MERKLE_OWNER=$$;export MERKLE_OWNER
	exec /bin/sh -c '. "$LIB_DIR/merkle/root.sh";merkle_exec "$@"' merkle "$@"
)
merkle_stop() {
	[ -z "$1" ] || { kill -KILL "$1" 2>/dev/null || :;wait "$1" 2>/dev/null || :; }
}
merkle_io() {
	"$@" <&6 & job=$!
	echo "$job" > job || return 1
	code=0;wait "$job" || code=$?
	: > job || return 1
	job=
	return "$code"
}
merkle_exec() {
	trap - 0
	[ "$#" -eq 1 ] || exit 1
	case $1 in 0|[1-9]|[1-4][0-9]|5[0-2]) ;; *) exit 1 ;; esac
	tree=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-merkle.XXXXXXXX") || exit 1
	job=;guard=;parent_guard=;keeper=
	trap 'stop_children "$keeper" "$guard" "$parent_guard";merkle_stop "$job";rm -rf "$tree"' 0
	trap 'exit 143' INT HUP TERM
	owner=${MERKLE_OWNER-$PPID}
	[ "$owner" -gt 1 ] && [ "$PPID" -gt 1 ] || exit 1
	watch_parent "$owner" "$$" & guard=$!
	if [ "$owner" != "$PPID" ];then watch_parent "$PPID" "$$" & parent_guard=$!;fi
	CDPATH= cd "$tree" || exit 1
	tree=$PWD
	exec 6<&0
	: > job || exit 1
	(watch_parent "$$" "$guard" "$parent_guard";merkle_stop "$(cat job)";rm -rf "$tree") & keeper=$!
	merkle_io cat > current || exit 1
	bytes=$(wc -c < current) || exit 1
	[ "$bytes" -gt 0 ] && [ "$((bytes%32))" -eq 0 ] || exit 1
	count=$((bytes/32));level=$1
	merkle_io awk 'BEGIN{for(i=0;i<32;i++)printf "%c",0}' > zero || exit 1
	while [ "$level" -gt 0 ];do
		merkle_io cat zero zero > pair || exit 1
		merkle_io openssl dgst -sha256 -binary pair > next-zero || exit 1
		merkle_io mv next-zero zero || exit 1
		level=$((level-1))
	done
	width=1
	while [ "$width" -lt "$count" ];do width=$((width*2));done
	while [ "$count" -lt "$width" ];do merkle_io cat zero >> current || exit 1;count=$((count+1));done
	while [ "$width" -gt 1 ];do
		: > next || exit 1
		pair=0
		while [ "$pair" -lt "$((width/2))" ];do
			merkle_io dd if=current of=pair bs=64 skip="$pair" count=1 2>/dev/null || exit 1
			merkle_io openssl dgst -sha256 -binary pair >> next || exit 1
			pair=$((pair+1))
		done
		merkle_io mv next current || exit 1
		width=$((width/2))
	done
	merkle_io cat current
}
