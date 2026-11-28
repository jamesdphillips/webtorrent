. "$ICE_ROOT/browser-association-plan.sh"
browser_association_tick() {
 read -r association_local <"$restart_stage/local-port"||return 1
 read -r association_peer association_max <"$restart_stage/sctp"||return 1
 if [ ! -f "$restart_stage/association-started" ];then
  cp "$restart_stage/remote.sdp" "$root/remote-current.next"&&mv "$root/remote-current.next" "$root/remote-current.sdp"||return 1
  : >"$restart_stage/association-started"
 fi
 if [ -f "$restart_stage/association-bound" ];then
  awk '$7=="ESTABLISHED"{ok=1}END{exit !ok}' "$root/channel.stats"&&return 0
  return 2
 fi
 if awk '$7=="ESTABLISHED"{ok=1}END{exit !ok}' "$root/channel.stats";then
  channel_event shutdown "$(transport_now "$udp_binary")"||return 1
  [ "$(cat "$root/app.status")" = ACCEPTED ]||return 1
 fi
 awk '$7=="CLOSED"{ok=1}END{exit !ok}' "$root/channel.stats"||return 2
 channel_event retire "$(transport_now "$udp_binary")"||return 1
 [ "$(cat "$root/app.status")" = ACCEPTED ]||return 2
 awk '$1==0&&$2==0&&$4==0&&$6==0&&$8==0{ok=1}END{exit !ok}' "$root/app.metrics"||return 2
 if [ "$association_local" = 0 ]||[ "$association_peer" = 0 ];then
  [ "${CHANNEL_LOCAL_PORT-5000}" = 0 ]||printf '%s\n' "${CHANNEL_LOCAL_PORT-5000}" >"$root/sctp-last-local"||return 1
  CHANNEL_LOCAL_PORT=0
  cp "$restart_stage/sctp" "$root/sctp.next"&&mv "$root/sctp.next" "$root/sctp"||return 1
  : >"$root/sctp-disabled";return 0
 fi
 association_status=0;channel_rebind "$association_local" "$association_peer" "$association_max"||association_status=$?
 case $association_status in 0) ;;2) return 2;;*) return 1;;esac
 : >"$restart_stage/association-bound";rm -f "$root/sctp-disabled"
 deadline=$(($(transport_now "$udp_binary")+180000))
 return 2
}
