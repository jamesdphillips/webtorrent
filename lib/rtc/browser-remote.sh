. "$ICE_ROOT/browser-media.sh"
browser_remote_read() {
	remote_sdp=$root/$1.sdp
	DTLS_SETUP=active
	if [ "${BROWSER_DTLS-no}" = yes ];then dtls_role_choose "$remote_sdp" "$1"||return 1;fi
	awk -v dir="$root" -f "$ICE_ROOT/browser-offer.awk" "$remote_sdp" > "$root/remote-plan"||return 1
	read -r remote_ufrag < "$root/ufrag"&&read -r password < "$root/password"&&read -r mid < "$root/mid"||return 1
 read -r remote_sctp_port ignored <"$root/sctp"||return 1
 if [ "$1" = answer ]&&[ "${CHANNEL_LOCAL_PORT-5000}" = 0 ];then [ "$remote_sctp_port" = 0 ]||return 1;fi
 if [ "$remote_sctp_port" = 0 ]||[ "${CHANNEL_LOCAL_PORT-5000}" = 0 ];then
  CHANNEL_LOCAL_PORT=0;CHANNEL_WAIT_DTLS=yes;: >"$root/sctp-disabled"
 fi
	printf '%s\n' "${CHANNEL_DTLS_CLIENT-yes}" >"$root/dtls-client"
}
browser_remote_wait() {
	answer_deadline=$(($(transport_now "$udp_binary")+50000))
	until [ -f "$root/remote-answer-ready" ];do
		[ ! -f "$root/stop" ]&&[ ! -f "$root/release" ]||return 1
		[ "$(transport_now "$udp_binary")" -lt "$answer_deadline" ]||return 1
		for child in $jobs;do kill -0 "$child"||return 1;done
		sleep .025
	done
 media_status=0;browser_media_initial answer||media_status=$?
 [ "$media_status" != 0 ]||return 0
	local_mid=$mid
	browser_remote_read answer||return 1
	[ "$mid" = "$local_mid" ]||return 1
	: >"$root/answer-ready"
}
browser_remote_commit() {
	cp "$restart_stage/remote.sdp" "$root/remote-current.next"&&mv "$root/remote-current.next" "$root/remote-current.sdp"||return 1
	remote_sdp=$root/remote-current.sdp
}
