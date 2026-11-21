. "$LIB_DIR/core/children.sh"
work_close() {
	trap '' INT HUP TERM
	stop_children ${peer_jobs-}
	stop_children ${rtc_jobs-}
	stop_children "${udp_request-}" "${fetch_child-}" "${dht_pid-}"
	[ -z "${http_pending-}" ] || resume_http_close || :
	[ -z "${stage-}" ] || rm -rf "$stage"
	rm -rf "$work"
}
work_open() {
	peer_jobs=
	stage=
	fetch_child=
	http_pending=
	udp_request=
	dht_pid=
	work=$(mktemp -d "${TMPDIR:-/tmp}/$1.XXXXXXXX") || exit 1
	case $work in /*) ;; *) work=$PWD/$work ;; esac
	trap 'work_close' 0
	trap 'exit 129' HUP
	trap 'exit 130' INT
	trap 'exit 143' TERM
}
