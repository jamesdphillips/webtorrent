seed_group_stop() {
	kill -TERM -- "-$1" 2>/dev/null || kill "$1" 2>/dev/null || :
	wait "$1" 2>/dev/null || :
	group_tries=0
	while kill -0 -- "-$1" 2>/dev/null; do
		group_tries=$((group_tries+1))
		if [ "$group_tries" -ge 50 ]; then kill -KILL -- "-$1" 2>/dev/null || :;break;fi
		sleep .1
	done
}
