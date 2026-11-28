browser_update_describe() {
 description_bases=$root/active-bases;description_target=$restart_stage/local;description_version=$((local_sdp_version+1))
 description_remote_offer=$restart_stage/remote.sdp
 saved_setup=${DTLS_SETUP-active};DTLS_SETUP=passive;[ "${CHANNEL_DTLS_CLIENT-yes}" != yes ]||DTLS_SETUP=active
 read -r description_sctp_port <"$restart_stage/local-port"||return 1
 browser_identity_description
 browser_description "$1"||return 1
 unset description_sctp_port description_identity
 DTLS_SETUP=$saved_setup
 ice_event description 1 1||return 1
 [ "$event" = DESCRIPTION ]||return 1
 read -r update_priority update_type update_tcp update_role update_remote <<EOF_SELECTED
$payload
EOF_SELECTED
 ice_route "$token" "$restart_stage/selected.address"||return 1
 update_family=IP4;case $token in 6:*) update_family=IP6;;esac
 update_host=$route_host;update_port=$route_port
 update_proto=UDP;[ "$update_tcp" = - ]||update_proto=TCP
 ice_route "$update_remote" "$restart_stage/remote-selected.address"||return 1
 awk -v host="$update_host" -v port="$update_port" -v family="$update_family" -v proto="$update_proto" \
  -v kind="$1" -v role="$update_role" -v remote_host="$route_host" -v remote_port="$route_port" \
  -v priority="$update_priority" -v type="$update_type" -v tcp="$update_tcp" -f "$ICE_ROOT/browser-update-description.awk" \
  "$restart_stage/local.sdp" >"$restart_stage/local.next"&&mv "$restart_stage/local.next" "$restart_stage/local.sdp"||return 1
 local_sdp_version=$description_version
 unset description_bases description_target description_version description_remote_offer
 browser_restart_publish "$1"
}
