. "$ICE_ROOT/agent-helper.sh"
. "$LIB_DIR/ice/check.sh"
ice_multi_awk() {
	case ${ICE_NOMINATION_POLICY-all} in all|single) ;; *) return 1 ;; esac
	ice_check_awk_exec -f "$LIB_DIR/core/rto.awk" -f "$LIB_DIR/ice/consent.awk" -f "$ICE_ROOT/consent-agent.awk" -f "$ICE_ROOT/restart-agent.awk" \
    -v nomination_policy="${ICE_NOMINATION_POLICY-all}" -f "$ICE_ROOT/candidate-await.awk" -f "$ICE_ROOT/multi-incoming.awk" "$@"
}
ice_base_send() {
	base_id=$(awk -v address="$1" '$2==address{print $1}' "$root/bases")
	[ -n "$base_id" ] || return 1
	base=$root/base$base_id
	read -r index < "$base/controller-out"
	[ ! -f "$base/out/$index" ] || return 1
	cat "$2" "$3" > "$base/out/.next" && mv "$base/out/.next" "$base/out/$index" || return 1
	printf '%s\n' "$(((index+1)%32))" > "$base/controller-out"
}
ice_multi_send() {
	ice_event send "$(transport_now "$udp_binary")" "$(openssl rand -hex 12)"
	[ "$event" = SEND ] || return 0
	request_token=$token
	request_nonce=$(printf '%s' "$payload" | cut -c17-40)
	ice_write_hex "$payload" > "$root/unsigned"
	ice_seal "$password" < "$root/unsigned" > "$root/$request_token"
	ice_event bind "$(transport_now "$udp_binary")" "$request_token" "$request_nonce"
	[ "$event" = BOUND ] || return 1
	ice_event destination "$request_token"
	[ "$event" = TARGET ] || return 1
	ice_route "$payload" "$root/$request_token.to"
	ice_base_send "$token" "$root/$request_token.to" "$root/$request_token"
	printf '%s %s %s\n' "$request_token" "$token" "$payload" >> "$root/sent"
}
ice_multi_retry() {
	saved_token=$1
	printf '%s\n' "$saved_token" >> "$root/retries"
	ice_event destination "$saved_token"
	[ "$event" = TARGET ] || return 1
	ice_base_send "$token" "$root/$saved_token.to" "$root/$saved_token"
}
