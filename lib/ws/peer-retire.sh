peer_slot_reap() {
	mkdir "$path/app-lock" 2>/dev/null||return 0
	rm -f "$path/transport.ready"
	if [ -f "$path/seed-attached" ]&&[ ! -f "$path/seed-detached" ];then
		rmdir "$path/app-lock";return 0
	fi
	peer_status=0;wait "$peer_pid"||peer_status=$?
	peer_alive=
	for peer_job in $jobs;do
		[ "$peer_job" = "$peer_pid" ]||peer_alive="$peer_alive $peer_job"
	done
	jobs=$peer_alive
	printf '%s %s\n' "$peer_token" "$peer_status" >"$peer_root/peer-retired"
	if [ "$peer_status" -ne 0 ];then
		rm -rf "$peer_root/last-failed";mkdir "$peer_root/last-failed"
		for peer_log in owner.log transport.log stream.log channel.log channel.stats app.metrics client.status owner.status component.status stream.status stream-input.status stream-output.status;do
			[ ! -f "$path/$peer_log" ]||tail -c 4096 "$path/$peer_log" >"$peer_root/last-failed/$peer_log"
		done
		cp "$peer_root/peer-retired" "$peer_root/last-failed/peer"
		for peer_log in owner.phase events.audit agent.error transcript remote-plan bases selected consent-started consent-ended consent-path consent-sent consent-received dtls-started dtls-ready dtls-server-bound dtls-client dtls-info dtls-actors server.sockets;do
			[ ! -f "$path/$peer_log" ]||tail -c 4096 "$path/$peer_log" >"$peer_root/last-failed/$peer_log"
		done
		if [ -f "$path/app.out" ];then wc -c <"$path/app.out" >"$peer_root/last-failed/app-bytes";fi
		for peer_log in base1/consent-stopped base1/consent-until base1/actors release-timeout stream/input-abandoned stream/remote-eof stream/shutdown-complete;do
			[ ! -f "$path/$peer_log" ]||tail -c 4096 "$path/$peer_log" >"$peer_root/last-failed/${peer_log##*/}"
		done
	fi
	read -r peer_role <"$path/signal-role"
	if [ "$peer_role" = offer ];then peer_offer_clear
	else
		for peer_suffix in json peer id sdp answer;do rm -f "$work/signal$peer_slot.$peer_suffix";done
		rm "$work/signal$peer_slot.ready"
	fi
	rm -rf "$path"
	rm "$work/slot$peer_slot"
}
