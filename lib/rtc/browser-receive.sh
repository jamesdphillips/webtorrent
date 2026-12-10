. "$ICE_ROOT/consent-helper.sh"
browser_receive_packet() {
	udp_packet||return 1
	source_endpoint=$(od -An -v -tu1 "$udp_dir/from"|awk -f "$ICE_ROOT/endpoint.awk")||return 1
	kind=$(od -An -N2 -tx1 "$udp_dir/body"|tr -d ' \n') || return 1
	case $kind in 0001|0101|0111) ;; *)
		if [ -f "$root/dtls-started" ];then browser_dtls_in "$local_endpoint"||return 1;fi
		return 0 ;;
	esac
	[ "$kind" = 0001 ]||[ -n "${password-}" ]||return 0
	key=${password-};[ "$kind" != 0001 ]||key=$own_password
	previous_key=no;staged_key=no
	if ! ice_auth "$key" < "$udp_dir/body" > "$root/accepted";then
		if [ "$kind" = 0001 ]&&[ -n "${staged_password-}" ]&&ice_auth "$staged_password" <"$udp_dir/body" >"$root/accepted";then
			key=$staged_password;staged_key=yes
		else
		[ "${restart_previous-no}" = yes ]||return 0
		key=$old_password;[ "$kind" != 0001 ]||key=$old_own_password
		ice_auth "$key" < "$udp_dir/body" > "$root/accepted"||return 0
		previous_key=yes
		fi
	fi
	command=receive;[ "$kind" != 0001 ]||command=request
	[ "$previous_key" != yes ]||command=old-$command
	[ "$staged_key" != yes ]||command=stage-request
	if [ "${browser_early-no}" != yes ]&&[ "$command" = request ]&&[ -z "${tcp_connection-}" ];then
		staged=0;nomination_stage "$source_endpoint" "$local_endpoint"||staged=$?
		case $staged in 0) return 0 ;; 1) ;; *) return 1 ;; esac
	fi
	if [ -n "${tcp_connection-}" ];then
		case $command in
			request|old-request|stage-request) ice_event "tcp-$command" "$(transport_now "$udp_binary")" "$tcp_connection" "$tcp_role" "$(ice_hex_file "$root/accepted")"||return 1;;
			*) ice_event "tcp-$command" "$(transport_now "$udp_binary")" "$tcp_connection" "$(ice_hex_file "$root/accepted")" "$(openssl rand -hex 8)"||return 1;;
		esac
		case $event:$token:$payload in REPLY:0:*|STATE:*:1|TCP-CONSENT:active:*) : >"$tcp_receive_base/ice-valid";;esac
	else
	ice_event "$command" "$(transport_now "$udp_binary")" "$source_endpoint" "$local_endpoint" "$(ice_hex_file "$root/accepted")" "$(openssl rand -hex 8)"||return 1
	fi
	printf '%s %s\n' "$event" "$token" >> "$root/transcript"||return 1
	if [ "$event" = REPLY ];then
		[ "$previous_key" != yes ]||[ ! -f "$root/restart-data-paused" ]||return 0
		ice_write_hex "$payload" > "$root/unsigned-reply"||return 1
		ice_seal "$key" < "$root/unsigned-reply" > "$root/response"||return 1
		if [ -n "${tcp_connection-}" ];then ice_tcp_send "$tcp_connection" "$udp_dir/from" "$root/response"||return 1
		else ice_base_send "$local_endpoint" "$udp_dir/from" "$root/response"||return 1;fi
	elif { [ "$event" = CONSENT ]||[ "$event" = TCP-CONSENT ]; }&&[ -f "$root/consent-started" ];then
		status=0;consent_apply||status=$?
		browser_consent_result "$status"||return 1
		printf '%s\n' "$(transport_now "$udp_binary")" >> "$root/consent-received"||return 1
	fi
	return 0
}
browser_receive_base() {
	receive_base=${tcp_receive_base:-$root/base$id}
	for receive_lane in stun stun stun stun in;do
		udp_dir=$root/received
		receive_counter=$receive_base/controller-in
		if [ "$receive_lane" = stun ];then receive_counter=$receive_base/stun-in;fi
		[ -f "$receive_counter" ]||continue
		read -r index <"$receive_counter"||return 1
		[ -f "$receive_base/$receive_lane/$index" ]||continue
		mv "$receive_base/$receive_lane/$index" "$udp_dir/packet"||return 1
		printf '%s\n' "$(((index+1)%32))" >"$receive_counter"||return 1
		browser_receive_packet||return 1
	done
}
