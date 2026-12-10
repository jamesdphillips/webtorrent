channel_stream_shutdown_tick() {
	[ -f "$stream/shutdown" ]||[ -f "$root/channel.shutdown" ]||return 0
	stream_check=shutdown
	if { [ -f "$root/channel.shutdown" ]||[ -f "$stream/channel-closed" ]; }&&[ ! -f "$stream/remote-eof" ];then
		if [ -f "$stream/input-eof" ];then wait "$reader"||return 1
		else stop_children "$reader";fi
		reader=
		if [ -s "$stream/input" ]||[ -s "$stream/input-next" ];then : >"$stream/input-abandoned";fi
		: >"$stream/remote-eof"
	fi
	if [ -f "$stream/shutdown" ]&&{ [ -f "$stream/input-drained" ]||[ -f "$stream/channel-closed" ]; }&&[ ! -f "$stream/shutdown-requested" ]&&[ ! -f "$root/channel.shutdown" ];then
		if [ ! -f "$stream/channel-closed" ];then
			[ ! -f "$stream/close-requested" ]||return 0
			case $(awk 'NF>=21{print ($21&&$1>0)}' "$root/app.metrics") in
				1) channel_stream_command close "$sid"||return 1
					: >"$stream/close-requested";return 0;;
				0) ;;
				*) return 0;;
			esac
		fi
		shutdown_status=0;channel_stream_command shutdown ''||shutdown_status=$?
		case $shutdown_status in
			0) ;;
			2) [ ! -f "$root/channel.closed" ]||return 1
				shutdown_state=$(awk 'NR==1&&NF==8{print $7}' "$root/channel.stats")||return 1
				case $shutdown_state in '') return 0;;SHUTDOWN-*|CLOSED) ;;*) return 1;;esac ;;
			*) return 1 ;;
		esac
		: >"$stream/shutdown-requested"
	fi
	if [ -f "$root/channel.shutdown" ]&&[ ! -f "$stream/delivery" ]&&
		awk '$2==0&&$4==0&&$6==0&&$8==0{ok=1}END{exit !ok}' "$root/app.metrics";then
		: >"$stream/shutdown-complete"
	fi
}
