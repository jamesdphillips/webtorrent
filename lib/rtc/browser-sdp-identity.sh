browser_identity_new() {
 mkdir "$restart_stage/identity"||return 1
 case $1 in
 tls-id*)
  cp "$root/key.pem" "$restart_stage/identity/key.pem"&&cp "$root/cert.pem" "$restart_stage/identity/cert.pem"||return 1
  openssl rand -hex 16 >"$restart_stage/identity/tls-id"||return 1
  : >"$restart_stage/identity/identity-ready";;
 *) browser_identity "$restart_stage/identity"||return 1;;
 esac
 : >"$restart_stage/identity-change"
}
browser_identity_plan() {
 read -r identity_changed identity_client <"$restart_stage/identity-plan"||return 1
 case ${BROWSER_DTLS_ROLE-auto}:$identity_client in client:no|server:yes) return 1;;esac
 if [ "$identity_changed" = 1 ]||[ -f "$restart_stage/identity-change" ];then
  [ "$next_change" = restart ]||[ -s "$root/dtls-connection" ]||return 1
 fi
 browser_association_plan "$1"||return 1
 if [ "$identity_changed" = 1 ];then
  if [ "$1" = offer ]&&[ ! -d "$restart_stage/identity" ];then browser_identity_new identity||return 1;fi
  : >"$restart_stage/identity-change"
 fi
}
browser_identity_description() {
 description_identity=$root
 [ ! -d "$restart_stage/identity" ]||description_identity=$restart_stage/identity
 identity_client=${CHANNEL_DTLS_CLIENT-yes}
 [ ! -f "$restart_stage/identity-plan" ]||read -r ignored identity_client <"$restart_stage/identity-plan"||return 1
 DTLS_SETUP=active;[ "$identity_client" != no ]||DTLS_SETUP=passive
}
browser_identity_start() {
 if [ -d "$restart_stage/identity" ];then
  for identity_file in key.pem cert.pem tls-id;do cp "$restart_stage/identity/$identity_file" "$root/$identity_file"||return 1;done
 fi
 cp "$restart_stage/remote.sdp" "$root/remote-current.next"&&mv "$root/remote-current.next" "$root/remote-current.sdp"||return 1
 remote_sdp=$root/remote-current.sdp
 read -r ignored CHANNEL_DTLS_CLIENT <"$restart_stage/identity-plan"||return 1
 DTLS_SETUP=active;[ "$CHANNEL_DTLS_CLIENT" != no ]||DTLS_SETUP=passive
 browser_dtls_replace||return 1
 : >"$restart_stage/identity-started"
}
browser_identity_finish() {
 [ "${dtls_replacing-no}" != yes ]||return 0
 peer_limit_code=0;browser_peer_settings||peer_limit_code=$?
 case $peer_limit_code in 0) ;;2) return 0;;*) return 1;;esac
 restart_state=idle
 rm -f "$root/association-transition" "$root/identity-transition"
 printf '%s\n' "$restart_serial" >"$root/restart.done"
}
browser_identity_receive() {
 [ -f "$root/identity-transition" ]&&[ "$restart_state" = checking ]||return 0
 read -r identity_base <"$root/dtls-base"||return 1
 read -r identity_connection <"$root/dtls-connection"||:
 [ "$1" = "$identity_base" ]&&[ "${tcp_connection-}" = "$identity_connection" ]&&udp_same_peer "$udp_dir/from" "$root/dtls-remote"
}
