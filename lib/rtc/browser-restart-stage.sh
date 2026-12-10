. "$ICE_ROOT/browser-restart-early.sh"
browser_restart_describe() {
	browser_restart_early_open||return 1
	saved_ufrag=$own_ufrag;saved_password=$own_password;saved_setup=${DTLS_SETUP-active}
	read -r own_ufrag own_password <"$restart_stage/gather/credentials"||return 1
	description_bases=$restart_stage/new-bases;description_target=$restart_stage/local;description_version=$((local_sdp_version+1))
	description_remote_offer=$restart_stage/remote.sdp
	if [ "$1" = answer ];then DTLS_SETUP=passive;[ "${CHANNEL_DTLS_CLIENT-yes}" != yes ]||DTLS_SETUP=active;fi
	read -r description_sctp_port <"$restart_stage/local-port"||return 1
 browser_identity_description
 browser_description "$1"||return 1
 unset description_sctp_port description_identity
	local_sdp_version=$description_version
	own_ufrag=$saved_ufrag;own_password=$saved_password;DTLS_SETUP=$saved_setup
	unset description_bases description_target description_version description_remote_offer
 browser_restart_publish "$1"
}
browser_restart_discard() {
	if [ -n "${staged_password-}" ];then
		ice_event stage-drop||return 1;[ "$event" = STAGED ]||return 1
		unset staged_ufrag staged_password
	fi
	if [ -d "$restart_stage/gather" ];then : >"$restart_stage/gather/stop";browser_owned_wait "$restart_manager";fi
	if [ -f "$restart_stage/new-bases" ];then
		while read -r id ignored;do rm -f "$root/base$id"||return 1;done <"$restart_stage/new-bases"
	fi
	cp "$root/active-bases" "$root/bases"&&cp "$root/bases" "$root/receive-bases"
}
browser_restart_fail() {
	printf '%s %s\n' "$restart_serial" "$1" >"$root/restart.failed"||return 1
 [ ! -f "$restart_stage/identity-started" ]||return 1
	browser_restart_discard||return 1
	rm -f "$root/association-transition" "$root/identity-transition"
	restart_state=failed
}
browser_restart_apply() {
 peer_limit_code=0
 [ -f "$restart_stage/identity-change" ]||browser_peer_settings||peer_limit_code=$?
 case $peer_limit_code in 0) ;;2) return 0;;*) return 1;;esac
	read -r next_own_ufrag next_own_password <"$restart_stage/gather/credentials"||return 1
	read -r next_remote_ufrag <"$restart_stage/ufrag"&&read -r next_password <"$restart_stage/password"||return 1
 read -r next_lite <"$restart_stage/ice-lite"||return 1
	ice_event restart "$(transport_now "$udp_binary")" "$next_own_ufrag" "$next_own_password" "$next_remote_ufrag" "$next_lite"||return 1
	[ "$event" = RESTARTED ]||return 1
	own_ufrag=$next_own_ufrag;own_password=$next_own_password;remote_ufrag=$next_remote_ufrag;password=$next_password
	browser_remote_commit||return 1
	cp "$restart_stage/ice-lite" "$root/ice-lite"&&cp "$restart_stage/ufrag" "$root/ufrag"&&cp "$restart_stage/password" "$root/password"||return 1
	rm -f "$root/nominations/"*;: >"$root/nominations/index"
	nomination_done=no;nomination_serial=0;nomination_due=0
	browser_candidates_local "$restart_stage/new-bases"||return 1
	ice_event stage-adopt||return 1;[ "$event" = STAGED ]||return 1
	unset staged_ufrag staged_password
	browser_candidates_resolved "$restart_stage/gather/resolved"&&browser_candidates_start||return 1
	restart_state=checking;restart_limit=$(($(transport_now "$udp_binary")+180000))
}
. "$ICE_ROOT/browser-restart-commit.sh"

browser_restart_publish() {
	cp "${2-$restart_stage/local.sdp}" "$root/restart.out.next"&&mv "$root/restart.out.next" "$root/restart.out.sdp"||return 1
	printf '%s %s\n' "$restart_serial" "$1" >"$root/restart.out.meta"||return 1
	printf '%s\n' "$restart_serial" >"$root/restart.out.ready"
}
