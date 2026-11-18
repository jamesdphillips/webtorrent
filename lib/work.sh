. "$SRC_DIR/../lib/children.sh"
work_close() {
	stop_children "${udp_request-}" "${fetch_child-}" "${dht_pid-}"
	[ -z "${stage-}" ] || rm -rf "$stage"
	rm -rf "$work"
}
work_open() {
	stage=
	fetch_child=
	udp_request=
	dht_pid=
	work=$(mktemp -d "${TMPDIR:-/tmp}/$1.XXXXXXXX") || exit 1
	case $work in /*) ;; *) work=$PWD/$work ;; esac
	trap 'work_close' 0
	trap 'exit 129' HUP
	trap 'exit 130' INT
	trap 'exit 143' TERM
}
