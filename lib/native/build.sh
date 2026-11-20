native_build_open() {
	[ "$#" -eq 1 ] && [ -n "$1" ] || exit 1
	case $1 in /*) output=$1 ;; *) output=$PWD/$1 ;; esac
	[ ! -d "$output" ] || { printf 'Output must be a file.\n' >&2; exit 1; }
	. "$LIB_DIR/core/work.sh"
	work_open webtorrent-native-build
	native_output_stage=
	trap '[ -z "$native_output_stage" ] || rm -f "$native_output_stage";work_close' 0
	. "$LIB_DIR/native/c-source.sh"
}
