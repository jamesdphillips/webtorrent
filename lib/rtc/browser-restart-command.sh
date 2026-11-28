browser_restart_command() {
	[ -s "$root/restart.request" ]||return 0
	read -r input_serial input_kind input_extra <"$root/restart.request"||return 1
	rm "$root/restart.request"||return 1
	case $input_serial in ''|*[!0-9]*|0|0*|???????????*) return 0;;esac
	[ "$input_serial" -le 2147483647 ]&&[ -z "$input_extra" ]||return 0
	if [ "$input_kind" = remote-answer ];then
		case $restart_state in await-answer|await-update-answer) ;;*) return 0;;esac
  [ "$input_serial" = "$restart_serial" ]||return 0
		cp "$root/restart.in.sdp" "$restart_stage/remote.sdp"||return 1
		if ! browser_restart_validate answer;then printf '%s invalid-answer\n' "$input_serial" >"$root/restart.rejected";return;fi
  case $restart_state:$next_change in
   await-update-answer:update) restart_state=update-apply;return;;
   await-answer:restart) ;;
   *) printf '%s invalid-answer\n' "$input_serial" >"$root/restart.rejected";return;;
  esac
		cp "$restart_stage/remote-plan" "$restart_stage/gather/remote-plan.next"&&mv "$restart_stage/gather/remote-plan.next" "$restart_stage/gather/remote-plan"||return 1
		restart_state=resolve;return
	fi
	case $restart_state:$input_kind in idle:update|idle:offer|failed:offer|idle:remote-offer|failed:remote-offer) ;;*) return 0;;esac
	[ "$input_serial" -gt "$restart_serial" ]&&[ -f "$root/channel-established" ]||return 0
	prior_restart_stage=${restart_stage-};restart_stage=$root/restart$input_serial
	mkdir "$restart_stage"||return 1
 next_change=restart;[ "$input_kind" != update ]||next_change=update
	if [ "$input_kind" = remote-offer ];then
		cp "$root/restart.in.sdp" "$restart_stage/remote.sdp"||return 1
		if ! browser_restart_validate offer||{ [ "$next_change" = update ]&&[ "$restart_state" != idle ]; };then rm -rf "$restart_stage";restart_stage=$prior_restart_stage;printf '%s invalid-offer\n' "$input_serial" >"$root/restart.rejected";return;fi
	fi
	next_stage=$restart_stage
	if [ "$restart_state" = failed ];then
		restart_stage=$prior_restart_stage;browser_restart_discard||return 1;rm -rf "$restart_stage";restart_stage=$next_stage
	fi
	restart_serial=$input_serial
 if [ "$next_change" = update ];then
  restart_state=update-offer;[ "$input_kind" != remote-offer ]||restart_state=update-answer
  restart_limit=$(($(transport_now "$udp_binary")+50000));return
 fi
	browser_restart_snapshot&&browser_restart_gather||return 1
	restart_state=gather-offer;[ "$input_kind" != remote-offer ]||restart_state=gather-answer
}
