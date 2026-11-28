browser_restart_commit() {
	browser_dtls_update "$selected_local" "$selected_remote" "${selected_connection-}"||return 1
	while read -r id ignored;do : >"$root/base$id/stop"||return 1;done <"$root/restart-old-bases"
	[ -z "$previous_stage" ]||: >"$previous_stage/gather/stop"
	for old_job in $old_jobs;do browser_owned_wait "$old_job";done
	while read -r id ignored;do rm -rf "$root/base$id"||return 1;done <"$root/restart-old-bases"
	[ -z "$previous_stage" ]||rm -rf "$previous_stage"
	cp "$restart_stage/new-bases" "$root/active-bases"&&cp "$root/active-bases" "$root/bases"&&cp "$root/bases" "$root/receive-bases"||return 1
	active_manager=$restart_manager;active_stage=$restart_stage;restart_state=idle;restart_previous=no
	unset old_password old_own_password
	rm -f "$root/restart-data-paused" "$root/restart.failed"
 if [ -f "$restart_stage/identity-change" ];then
  browser_identity_start||return 1;restart_state=identity-wait
 else rm -f "$root/association-transition";printf '%s\n' "$restart_serial" >"$root/restart.done";fi
}

