stop_children() {
	for child do
		[ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }
	done
}
watch_parent() {
	watch_pid=$1;shift
	trap - 0
	watch_sleep=
	trap 'stop_children "$watch_sleep"' 0
	trap 'exit 143' INT HUP TERM
	while kill -0 "$watch_pid" 2>/dev/null;do
		sleep .25 & watch_sleep=$!
		wait "$watch_sleep" || exit
		watch_sleep=
	done
	stop_children "$@"
}
