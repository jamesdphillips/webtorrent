transport_alive() {
	kill -0 "$1" 2>/dev/null&&return 0
	component_status=0;wait "$1"||component_status=$?
	printf '%s %s\n' "$2" "$component_status" >"$root/component.status"
	return 1
}
transport_pipes_open() {
	mkfifo "$root/send" "$root/receive"
	exec 3<>"$root/send" 4<>"$root/receive"
}
transport_setup_tick() {
 [ ! -f "$root/media-rejected" ]||{ printf 'webtorrent: SDP media stream is rejected\n' >&2;return 1; }
 if [ -f "$root/sctp-disabled" ]&&[ -f "$root/answer-ready" ];then printf 'webtorrent: SCTP association is disabled\n' >&2;return 1;fi
	setup_now=$(transport_now "$root/udp") || return 1
	[ "$setup_now" -lt "$deadline" ]||return 1
	if [ "$phase" = answer ]&&[ "${BROWSER_SIGNAL_ROLE-answer}" = offer ]&&[ -f "$root/offer-ready" ];then
		phase=remote-answer;deadline=$((setup_now+50000))
	fi
	if { [ "$phase" = answer ]||[ "$phase" = remote-answer ]; }&&[ -f "$root/answer-ready" ];then
		phase=channel;deadline=$((setup_now+180000))
	fi
	[ "$setup_now" -lt "$deadline" ]
}
transport_stream_start() {
	"$peer_shell" "$ICE_ROOT/channel-stream.sh" "$root" "$2" "$1" "$3" \
		<"$root/send" >"$root/receive" 3>&- 4<&- 2>"$root/stream.log" & stream=$!
}
# Local release discards unread output after the caller has detached.
# Remote close keeps output for its reader and delivers EOF after consumption.
transport_stream_release() {
	close_mode=$1;close_limit=${WT_TRANSPORT_CLOSE_MS-300000}
	case $close_limit in ''|*[!0-9]*|???????*) return 1;;esac
	[ "$close_limit" -gt 0 ]&&[ "$close_limit" -le 300000 ]||return 1
	case $close_mode in local|remote) ;;*) return 1;;esac
	phase=draining
	exec 3>&-
	if [ "$close_mode" = local ];then
		cat <"$root/receive" >/dev/null 4<&- & drain=$!
		: >"$root/stream/shutdown"
	fi
	close_deadline=$(($(transport_now "$root/udp")+close_limit))
	until [ -f "$root/stream/shutdown-complete" ];do
		[ "$(transport_now "$root/udp")" -lt "$close_deadline" ]||{ : >"$root/release-timeout";return 1; }
		transport_alive "$stream" stream||return 1
		transport_alive "$browser" browser||return 1
		[ ! -f "$root/stream/input-drained" ]||phase=shutdown
		sleep .01
	done
	phase=stream-stop
	: >"$root/stream/stop";wait "$stream"||return 1;stream=
	stop_children "$drain";drain=
	exec 4<&-
	[ ! -f "$root/stream/input-abandoned" ]
}
transport_media_tick() {
 if [ -f "$root/media-pending" ]||[ -f "$root/media-rejected" ];then
  phase=media;stop_children "$stream";stream=
  wait "$browser"||return 1;browser=
  [ -f "$root/media-closed" ]||return 1
  exit 0
 fi
}
