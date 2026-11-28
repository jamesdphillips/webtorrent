browser_peer_limit() {
 [ ! -f "$restart_stage/association-change" ]||return 0
 if [ ! -f "$restart_stage/limit-staged" ];then
  read -r peer_limit_port peer_limit_max <"$restart_stage/sctp"||return 1
  read -r peer_limit_old_port ignored <"$root/sctp"||return 1
  [ "$peer_limit_port" = "$peer_limit_old_port" ]||return 1
  cp "$restart_stage/sctp" "$root/sctp.next"&&mv "$root/sctp.next" "$root/sctp"||return 1
  channel_event peer-limit "$(transport_now "$udp_binary")" "$peer_limit_max"||return 1
  [ "$(cat "$root/app.status")" = ACCEPTED ]||return 1
  : >"$restart_stage/limit-staged"
 fi
 channel_event peer-limit-ready "$(transport_now "$udp_binary")"||return 1
 case $(cat "$root/app.status") in ACCEPTED) return 0;;REJECTED) return 2;;*) return 1;;esac
}
