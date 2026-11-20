. "$LIB_DIR/core/children.sh"
merkle_root() ( merkle_exec "$@"; )
merkle_exec() {
	trap - 0
	[ "$#" -eq 1 ] || exit 1
	case $1 in 0|[1-9]|[1-4][0-9]|5[0-2]) ;; *) exit 1 ;; esac
	tree=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-merkle.XXXXXXXX") || exit 1
	reader=
	trap 'stop_children "$reader";rm -rf "$tree"' 0
	trap 'exit 143' INT HUP TERM
	CDPATH= cd "$tree" || exit 1
	tree=$PWD
	exec 6<&0
	cat <&6 > current & reader=$!
	wait "$reader" || exit 1
	reader=
	bytes=$(wc -c < current) || exit 1
	[ "$bytes" -gt 0 ] && [ "$((bytes%32))" -eq 0 ] || exit 1
	count=$((bytes/32));level=$1
	awk 'BEGIN{for(i=0;i<32;i++)printf "%c",0}' > zero || exit 1
	while [ "$level" -gt 0 ];do
		cat zero zero > pair || exit 1
		openssl dgst -sha256 -binary pair > next-zero || exit 1
		mv next-zero zero || exit 1
		level=$((level-1))
	done
	width=1
	while [ "$width" -lt "$count" ];do width=$((width*2));done
	while [ "$count" -lt "$width" ];do cat zero >> current || exit 1;count=$((count+1));done
	while [ "$width" -gt 1 ];do
		: > next || exit 1
		pair=0
		while [ "$pair" -lt "$((width/2))" ];do
			dd if=current of=pair bs=64 skip="$pair" count=1 2>/dev/null || exit 1
			openssl dgst -sha256 -binary pair >> next || exit 1
			pair=$((pair+1))
		done
		mv next current || exit 1
		width=$((width/2))
	done
	cat current
}
