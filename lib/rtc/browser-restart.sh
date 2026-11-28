. "$ICE_ROOT/browser-sdp-identity.sh"
. "$ICE_ROOT/browser-association.sh"
. "$ICE_ROOT/browser-restart-command.sh"
. "$ICE_ROOT/browser-update.sh"
. "$ICE_ROOT/browser-peer-limit.sh"
. "$ICE_ROOT/browser-description.sh"
. "$ICE_ROOT/browser-restart-input.sh"
. "$ICE_ROOT/browser-restart-stage.sh"
browser_restart_open() {
	restart_state=idle;restart_previous=no;restart_serial=0;local_sdp_version=1;active_manager=;active_stage=;restart_manager=;old_jobs=
	cp "$root/bases" "$root/active-bases"&&cp "$remote_sdp" "$root/remote-current.sdp"||return 1
	remote_sdp=$root/remote-current.sdp
}
browser_restart_tick() {
	browser_restart_command||return 1
 [ ! -f "$root/media-rejected" ]||return 0
 if [ "$restart_state" = await-media-answer ];then
  if [ "$(transport_now "$udp_binary")" -ge "$restart_limit" ];then
   printf '%s media-answer-timeout\n' "$restart_serial" >"$root/restart.failed"
   browser_media_close
  fi
  return 0
 fi
	case $restart_state in idle|failed) return 0;;esac
	if [ "$(transport_now "$udp_binary")" -ge "$restart_limit" ];then browser_restart_fail timeout;return;fi
	case $restart_state in
  identity-wait) browser_identity_finish;;
  update-*|await-update-answer) browser_update_tick;;
		gather-offer|gather-answer)
			[ -f "$restart_stage/gather/ready" ]||return 0
			browser_restart_alias||return 1
			if [ "$restart_state" = gather-offer ];then
				browser_restart_describe offer||return 1
				restart_state=await-answer;restart_limit=$(($(transport_now "$udp_binary")+50000))
			else
				cp "$restart_stage/remote-plan" "$restart_stage/gather/remote-plan.next"&&mv "$restart_stage/gather/remote-plan.next" "$restart_stage/gather/remote-plan"||return 1
				peer_limit_code=0;browser_peer_limit||peer_limit_code=$?
				case $peer_limit_code in 0) ;;2) return 0;;*) return 1;;esac
				browser_restart_describe answer||return 1;restart_state=resolve
			fi;;
		resolve) [ ! -f "$restart_stage/gather/remote-ready" ]||browser_restart_apply;;
	esac
}
browser_restart_child_gone() {
	case $restart_state in idle|update-*|await-update-answer) return 1;;esac
	for old_job in $old_jobs;do
		if [ "$old_job" = "$1" ];then browser_owned_wait "$1";: >"$root/restart-data-paused";return 0;fi
	done
	if [ "$1" = "$restart_manager" ];then browser_restart_fail worker;return;fi
	return 1
}
