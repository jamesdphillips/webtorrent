build_datagram() ( build_datagram_exec "$@"; )
build_datagram_exec() {
	set -eu
	[ "$#" -eq 1 ] && [ -n "$1" ] || exit 1
	case $1 in /*) output=$1 ;; *) output=$PWD/$1 ;; esac
	[ ! -d "$output" ] || { printf 'Output must be a file.\n' >&2; exit 1; }
	. "$LIB_DIR/core/work.sh"
	work_open webtorrent-datagram-build
	. "$LIB_DIR/native/c-source.sh"
	c_source "$LIB_DIR/native/datagram.c" > "$work/datagram.c" || exit 1
	"$LIB_DIR/../../shcc-cli/bin/cc" -native "$work/datagram.c" -lc -o "$work/datagram" || exit 1
	mv "$work/datagram" "$output" || exit 1
}
