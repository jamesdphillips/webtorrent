. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/merkle/jobs.sh"
. "$LIB_DIR/merkle/proof.sh"
merkle_digest() {
    merkle_prefix=$1;set --
    for merkle_file in "$merkle_prefix"*;do
        [ -s "$merkle_file" ] || return 1
        set -- "$@" "$merkle_file"
        if [ "$#" -eq 128 ];then merkle_io openssl dgst -sha256 -binary "$@" || return 1;set --;fi
    done
    [ "$#" -eq 0 ] || merkle_io openssl dgst -sha256 -binary "$@"
}
merkle_launch() {
    export LIB_DIR
    MERKLE_OWNER=$$;export MERKLE_OWNER
    exec /bin/sh -c '. "$LIB_DIR/merkle/root.sh";merkle_exec "$@"' merkle "$@"
}
merkle_root() ( merkle_launch "$@"; )
merkle_zero() {
    merkle_io cat zero zero > pair && merkle_io openssl dgst -sha256 -binary pair > next-zero && merkle_io mv next-zero zero
}
merkle_exec() {
	trap - 0
	LC_ALL=C;export LC_ALL
	[ "$#" -ge 1 ] && [ "$#" -le 7 ] || exit 1
	case $1 in 0|[1-9]|[1-4][0-9]|5[0-2]) ;; *) exit 1 ;; esac
	if [ "$#" -gt 1 ];then case $2 in 0|[1-9]|[1-4][0-9]|5[0-2]) ;; *) exit 1 ;; esac;fi
	mode=${3-hashes}
	case $mode in
		proof) [ "$#" -eq 7 ] || exit 1 ;;
		cache)
			[ "$#" -eq 5 ] || exit 1
			cache=$4;expected=$5
			case $cache in /*) ;; *) cache=$PWD/$cache ;; esac ;;
		hashes|data|leaves) [ "$#" -le 3 ] || exit 1 ;;
		*) exit 1 ;;
	esac
	tree=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-merkle.XXXXXXXX") || exit 1
	job=;guard=;parent_guard=;keeper=
	trap 'stop_children "$keeper" "$guard" "$parent_guard";merkle_stop "$job";rm -rf "$tree"' 0
	trap 'exit 143' INT HUP TERM
	root_owner=${MERKLE_OWNER-$PPID}
	[ "$root_owner" -gt 1 ] && [ "$PPID" -gt 1 ] || exit 1
	watch_parent "$root_owner" "$$" & guard=$!
	if [ "$root_owner" != "$PPID" ];then watch_parent "$PPID" "$$" & parent_guard=$!;fi
	CDPATH= cd "$tree" || exit 1
	tree=$PWD
	exec 6<&0
	: > job || exit 1
	(watch_parent "$$" "$guard" "$parent_guard";merkle_stop "$(cat job)";rm -rf "$tree") & keeper=$!
	case $mode in
		proof) merkle_proof_prepare "$@" || exit 1 ;;
		hashes|cache) merkle_io cat > current || exit 1 ;;
		*) merkle_io split -b 16384 -a 6 - block- || exit 1
			merkle_digest block- > current || exit 1 ;;
	esac
	bytes=$(wc -c < current) || exit 1
	[ "$bytes" -gt 0 ] && [ "$((bytes%32))" -eq 0 ] || exit 1
	if [ "$mode" = leaves ];then merkle_io cat current;return;fi
	count=$((bytes/32));natural=$1;width=1
	while [ "$width" -lt "$count" ];do width=$((width*2));natural=$((natural+1));done
	if [ "$mode" = proof ];then height=$natural;else height=${2-$natural};fi
	[ "$height" -ge "$natural" ] || exit 1
	if [ "$mode" = cache ];then
		merkle_io mkdir cache || exit 1
		while [ "$natural" -lt "$height" ];do width=$((width*2));natural=$((natural+1));done
	fi
	level=$1
	merkle_io awk 'BEGIN{for(i=0;i<32;i++)printf "%c",0}' > zero || exit 1
	while [ "$level" -gt 0 ];do
		merkle_zero || exit 1
		level=$((level-1))
	done
	while [ "$count" -lt "$width" ];do merkle_io cat zero >> current || exit 1;count=$((count+1));done
	level=$1
	while [ "$width" -gt 1 ];do
		[ "$mode" != cache ] || merkle_io cp current "cache/$level" || exit 1
		merkle_io rm -f pair-* || exit 1
		merkle_io split -b 64 -a 6 current pair- || exit 1
		merkle_digest pair- > next || exit 1
		merkle_io mv next current || exit 1
		width=$((width/2))
		level=$((level+1))
	done
	if [ "$height" -gt "$natural" ];then
		level=$1
		while [ "$level" -lt "$natural" ];do merkle_zero || exit 1;level=$((level+1));done
		while [ "$natural" -lt "$height" ];do
			merkle_io cat current zero > pair || exit 1
			merkle_io openssl dgst -sha256 -binary pair > next || exit 1
			merkle_io mv next current || exit 1
			merkle_zero || exit 1
			natural=$((natural+1))
		done
	fi
	if [ "$mode" = cache ];then
		[ "$(od -An -v -tx1 current | tr -d ' \n')" = "$expected" ] || exit 1
		merkle_io cp current "cache/$height" && merkle_io mv cache "$cache"
	elif [ "$mode" = proof ];then merkle_proof_finish
	else merkle_io cat current;fi
}
