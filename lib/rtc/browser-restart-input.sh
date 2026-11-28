browser_restart_validate() {
	awk -v dir="$restart_stage" -f "$ICE_ROOT/browser-offer.awk" "$restart_stage/remote.sdp" >"$restart_stage/remote-plan"||return 1
	read -r next_remote_ufrag <"$restart_stage/ufrag"&&read -r next_password <"$restart_stage/password"||return 1
	read -r next_mid <"$restart_stage/mid"||return 1
	[ "$next_mid" = "$mid" ]||return 1
 if [ "$next_remote_ufrag" = "$remote_ufrag" ]&&[ "$next_password" = "$password" ];then next_change=update
 elif [ "$next_remote_ufrag" != "$remote_ufrag" ]&&[ "$next_password" != "$password" ];then next_change=restart
 else return 1;fi
	awk -v identity_plan="$restart_stage/identity-plan" -v kind="$1" -v change="$next_change" -v client="${CHANNEL_DTLS_CLIENT-yes}" -f "$ICE_ROOT/restart-validate.awk" \
		"$remote_sdp" "$restart_stage/remote.sdp"||return 1
}
browser_restart_snapshot() {
	[ "${restart_previous-no}" != yes ]||return 0
	restart_previous=yes;old_own_password=$own_password;old_password=$password
	cp "$root/active-bases" "$root/restart-old-bases"||return 1
	previous_manager=${active_manager-};previous_stage=${active_stage-};old_jobs=
	if [ -n "$previous_manager" ];then old_jobs=$previous_manager
	else
		while read -r id endpoint priority foundation tcp;do
			[ "$tcp" != active ]||continue
			[ -s "$root/base$id/owner-pid" ]||return 1
			read -r old_job <"$root/base$id/owner-pid"||return 1
			for job in $jobs;do [ "$job" != "$old_job" ]||old_jobs="$old_jobs $job";done
		done <"$root/active-bases"
	fi
}
browser_restart_gather() {
	mkdir "$restart_stage/gather"||return 1
	"$peer_shell" "$ICE_ROOT/browser-gather-worker.sh" "$restart_stage/gather" "$$" "$udp_binary" \
		3>&- 4<&- 5>&- 6>&- >"$restart_stage/gather.log" 2>&1 &restart_manager=$!
	jobs="$jobs $restart_manager"
	restart_limit=$(($(transport_now "$udp_binary")+100000))
}
browser_restart_alias() {
	[ ! -f "$restart_stage/new-bases" ]||return 0
	: >"$restart_stage/new-bases"||return 1
	while read -r local_id endpoint priority foundation tcp;do
		global_id=$((restart_serial*256+local_id))
		ln -s "$restart_stage/gather/base$local_id" "$root/base$global_id"||return 1
		printf '%s %s %s %s%s\n' "$global_id" "$endpoint" "$priority" "$foundation" "${tcp:+ $tcp}" >>"$restart_stage/new-bases"||return 1
	done <"$restart_stage/gather/bases"
	cat "$restart_stage/new-bases" >>"$root/bases"||return 1
	cp "$root/bases" "$root/receive-bases"
}
