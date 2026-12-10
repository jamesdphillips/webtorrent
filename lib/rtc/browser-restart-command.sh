browser_restart_command() {
 media_status=0;browser_media_poll||media_status=$?
 case $media_status in 0) return 0;;2) ;;*) return 1;;esac
 [ "${dtls_replacing-no}" != yes ]||return 0
	[ -s "$root/restart.request" ]||return 0
	read -r input_serial input_kind input_extra <"$root/restart.request"||return 1
	rm "$root/restart.request"||return 1
	case $input_serial in ''|*[!0-9]*|0|0*|???????????*) return 0;;esac
	[ "$input_serial" -le 2147483647 ]||return 0
 input_port=
 case $input_kind:$input_extra in port:*|offer:?*|identity*:?*|tls-id*:?*)
  case $input_extra in ''|*[!0-9]*|0?*|??????*) printf '%s invalid-port\n' "$input_serial" >"$root/restart.rejected";return;;esac
  if [ "$input_extra" -gt 65535 ]||{ [ "$input_extra" != 0 ]&&[ "$input_extra" = "${CHANNEL_LOCAL_PORT-5000}" ]; };then printf '%s invalid-port\n' "$input_serial" >"$root/restart.rejected";return;fi
  input_port=$input_extra
 ;;*) [ -z "$input_extra" ]||return 0;;esac
	if [ "$input_kind" = remote-answer ];then
		case $restart_state in await-answer|await-update-answer) ;;*) return 0;;esac
  [ "$input_serial" = "$restart_serial" ]||return 0
		cp "$root/restart.in.sdp" "$restart_stage/remote.sdp"||return 1
		if ! browser_restart_validate answer;then printf '%s invalid-answer\n' "$input_serial" >"$root/restart.rejected";return;fi
  case $restart_state:$next_change in
   await-update-answer:update|await-answer:restart) ;;
   *) printf '%s invalid-answer\n' "$input_serial" >"$root/restart.rejected";return;;
  esac
  if ! browser_identity_plan answer;then printf '%s invalid-answer\n' "$input_serial" >"$root/restart.rejected";return;fi
  browser_association_hold||return 1
  if [ "$restart_state" = await-update-answer ];then restart_state=update-apply;return;fi
		browser_restart_early_peer||return 1
		cp "$restart_stage/remote-plan" "$restart_stage/gather/remote-plan.next"&&mv "$restart_stage/gather/remote-plan.next" "$restart_stage/gather/remote-plan"||return 1
		restart_state=resolve;return
	fi
	case $restart_state:$input_kind in idle:identity|idle:identity-offer|idle:tls-id|idle:tls-id-offer|idle:port|idle:update|idle:offer|failed:identity-offer|failed:tls-id-offer|failed:offer|idle:remote-offer|failed:remote-offer) ;;*) return 0;;esac
	[ "$input_serial" -gt "$restart_serial" ]&&{ [ -f "$root/channel-established" ]||{ [ -f "$root/sctp-disabled" ]&&[ -f "$root/dtls-ready" ]; }; }||return 0
	prior_restart_stage=${restart_stage-};restart_stage=$root/restart$input_serial
	mkdir "$restart_stage"||return 1
 next_change=restart;case $input_kind in update|port) next_change=update;;identity|tls-id) [ ! -s "$root/dtls-connection" ]||next_change=update;;esac
 printf '%s\n' "${CHANNEL_LOCAL_PORT-5000}" >"$restart_stage/local-port"||return 1
 if [ -n "$input_port" ];then printf '%s\n' "$input_port" >"$restart_stage/local-port";: >"$restart_stage/association-change";fi
	if [ "$input_kind" = remote-offer ];then
		cp "$root/restart.in.sdp" "$restart_stage/remote.sdp"||return 1
		if ! browser_restart_validate offer||{ [ "$next_change" = update ]&&[ "$restart_state" != idle ]; }||! browser_identity_plan offer;then rm -rf "$restart_stage";restart_stage=$prior_restart_stage;printf '%s invalid-offer\n' "$input_serial" >"$root/restart.rejected";return;fi
	fi
 case $input_kind in identity*|tls-id*) browser_identity_new "$input_kind"||return 1;;esac
	next_stage=$restart_stage
	if [ "$restart_state" = failed ];then
		restart_stage=$prior_restart_stage;browser_restart_discard||return 1;rm -rf "$restart_stage";restart_stage=$next_stage
	fi
	restart_serial=$input_serial
 browser_association_hold||return 1
 if [ "$next_change" = update ];then
  restart_state=update-offer;[ "$input_kind" != remote-offer ]||restart_state=update-answer
  restart_limit=$(($(transport_now "$udp_binary")+50000));return
 fi
	browser_restart_snapshot&&browser_restart_gather||return 1
	restart_state=gather-offer;[ "$input_kind" != remote-offer ]||restart_state=gather-answer
}
