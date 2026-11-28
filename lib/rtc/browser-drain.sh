browser_dtls_drain() {
 [ ! -f "$root/association-transition" ]&&[ ! -f "$root/sctp-disabled" ]||return 0
	[ -s "$root/channel.shutdown" ]||return 0
	read -r close_state close_at close_rto close_sent close_extra <"$root/channel.shutdown"||return 0
	[ "$close_state" = complete ]&&[ -z "$close_extra" ]||return 1
	case $close_at:$close_rto in *[!0-9:]*|:*) return 1;;esac
	[ "$close_rto" -ge 1000 ]&&[ "$close_rto" -le 60000 ]||return 1
	case $close_sent in 0|1) ;;*) return 1;;esac
	close_now=$(transport_now "$udp_binary") || return 1
	[ "$close_at" -le "$close_now" ]||return 1
	if [ -f "$root/stream/shutdown-complete" ]&&[ -s "$root/dtls-connection" ];then
		read -r close_connection <"$root/dtls-connection"||return 1
		[ ! -f "$root/tcp-meta/$close_connection/lost" ]||close_sent=0
	fi
	close_reserve=0
	if [ -f "$root/dtls-base" ];then
		read -r close_base <"$root/dtls-base"||return 1
		while read -r close_id close_endpoint ignored;do
			if [ "$close_base" = "$close_endpoint" ]&&[ -f "$root/base$close_id/worker-pid" ];then close_reserve=3000;break;fi
		done <"$root/bases"
	fi
	# Keep final output/T2 replies, reserving relay cleanup time before the
	# unchanged native consent deadline closes the allocation's socket.
	if [ "$close_sent" -ne 0 ]&&[ "$close_now" -lt "$((close_at+2*close_rto))" ];then
		[ -n "${consent_expires-}" ]&&[ "$close_now" -ge "$((consent_expires-close_reserve))" ]||return 0
	fi
	: >"$root/dtls-drained"
}
browser_closed_wait() {
 [ ! -f "$root/media-pending" ]||return 1
 [ ! -f "$root/association-transition" ]&&[ ! -f "$root/sctp-disabled" ]||return 1
	[ -f "$root/channel.shutdown" ]&&[ -f "$root/stream/shutdown-complete" ]||return 1
	browser_dtls_drain||return 1
	[ -f "$root/dtls-drained" ]||return 1
	# The association is drained. Keep ownership until its controller stops us.
	while [ ! -f "$root/stop" ];do sleep .01;done
}
