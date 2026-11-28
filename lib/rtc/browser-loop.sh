. "$ICE_ROOT/browser-receive.sh"
udp_dir=$root/received;mkdir "$udp_dir"
. "$ICE_ROOT/nomination-buffer.sh"
nomination_buffer_open
if [ "${BROWSER_CONSENT-yes}" = yes ];then . "$ICE_ROOT/consent-helper.sh";fi
case ${BROWSER_REVERSE_RECEIVE-no} in
	yes) sort -k1,1nr "$root/bases" > "$root/receive-bases" ;;
	no) cp "$root/bases" "$root/receive-bases" ;;
	*) exit 1 ;;
esac
deadline=$(($(transport_now "$udp_binary")+180000))
[ "${BROWSER_DTLS:-no}" != yes ]||. "$ICE_ROOT/browser-dtls.sh"
restart_state=idle
if [ "${BROWSER_DTLS-no}" = yes ];then . "$ICE_ROOT/browser-restart.sh";browser_restart_open;fi
while [ ! -f "$root/stop" ];do
	if [ "${BROWSER_DTLS-no}" = yes ]&&browser_closed_wait;then break;fi
	if [ "${CHANNEL_APP_MODE-probe}" != general ]||{ [ ! -f "$root/channel-established" ]&&{ [ ! -f "$root/sctp-disabled" ]||[ ! -f "$root/dtls-ready" ]; }; };then
		[ "$(transport_now "$udp_binary")" -lt "$deadline" ]
	fi
	[ "${BROWSER_DTLS-no}" != yes ]||browser_restart_tick
 [ ! -f "$root/media-rejected" ]||break
	for child in $jobs;do
		if ! kill -0 "$child" 2>/dev/null;then
			if [ "${BROWSER_DTLS-no}" = yes ]&&browser_restart_child_gone "$child";then continue;fi
			[ "${BROWSER_DTLS-no}" = yes ]&&browser_closed_wait||exit 1;break
		fi
	done
	[ ! -f "$root/stop" ]||break
	tcp_connection=;tcp_receive_base=
	while read -r id local_endpoint ignored ignored;do
		browser_receive_base
	done < "$root/receive-bases"
	browser_tcp_poll
	nomination_flush
	ice_event tick "$(transport_now "$udp_binary")"
	if [ "$event" = RETRY ];then ice_multi_retry "$token";fi
	ice_multi_send
	ice_event status;[ "$event" = STATUS ]
	if [ "$token" = Failed ];then
		if [ "${BROWSER_DTLS-no}" = yes ]&&browser_closed_wait;then break;fi
		[ "${restart_previous-no}" = yes ]||exit 1
		[ "$restart_state" != checking ]||browser_restart_fail checks
	fi
	if [ "$token" = Completed ];then
		ice_event selected 1 1
		selected_connection=
		if [ "$event" = TCP-PATH ];then
			read -r selected_connection selected_local selected_remote ignored <<EOF_SELECTED
$token $payload
EOF_SELECTED
		else [ "$event" = PATH ];selected_local=$token;selected_remote=$payload;fi
		printf '%s %s\n' "$selected_local" "$selected_remote" > "$root/selected"
		if [ "${BROWSER_CONSENT-yes}" = yes ];then
			if [ "$restart_state" = checking ]||[ ! -f "$root/consent-started" ];then consent_open;rm -f "$root/restart-data-paused";fi
		fi
		if [ "${BROWSER_DTLS:-no}" = yes ];then
			if [ "$restart_state" = checking ];then browser_restart_commit
			elif [ -f "$root/dtls-started" ];then browser_dtls_update "$selected_local" "$selected_remote" "${selected_connection-}"
			else browser_dtls_open "$selected_local" "$selected_remote" "${selected_connection-}";fi
		fi
	fi
	if [ -f "$root/consent-started" ]&&[ ! -f "$root/restart-data-paused" ];then
		status=0;consent_tick||status=$?
		browser_consent_result "$status"
	fi
	[ ! -f "$root/dtls-started" ]||browser_dtls_tick
	sleep .01
done
[ ! -f "$root/media-rejected" ]||return 0
[ -s "$root/selected" ]
if [ "${BROWSER_DTLS:-no}" = yes ];then
	if [ "${CHANNEL_APP_MODE-probe}" = probe ];then [ -f "$root/verified" ]
	else [ -f "$root/channel-established" ];fi
fi
