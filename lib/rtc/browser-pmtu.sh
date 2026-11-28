browser_pmtu_route() {
 pmtu_epoch=$((${pmtu_epoch-0}+1));pmtu_max=0;pmtu_df=1;pmtu_extra=0;pmtu_mode=udp;pmtu_af=${1%%:*};pmtu_hop=$2
 if [ -n "${4-}" ];then pmtu_mode=direct-tcp;pmtu_df=0;pmtu_min=4096;pmtu_base=4096;pmtu_max=4096;return 0;fi
 pmtu_id=$(awk -v address="$1" 'NF<5&&$2==address{print $1}' "$root/bases")
 [ -n "$pmtu_id" ]||return 0
 if [ -f "$root/base$pmtu_id/optional" ];then
  pmtu_df=0
  read -r pmtu_mode <"$root/base$pmtu_id/transport"||return 0
  pmtu_server=$(od -An -v -tu1 "$root/base$pmtu_id/session/server"|awk -f "$ICE_ROOT/endpoint.awk")||return 0
  pmtu_hop=$(ice_route "$pmtu_server" "$root/pmtu.server"&&printf '%s\n' "$route_host")||return 0
  case $pmtu_mode:${pmtu_server%%:*}:$pmtu_af in
   udp:4:4|tcp:4:4|tls:4:4|tcp:6:6|tls:6:6) [ ! -f "$root/base$pmtu_id/session/df" ]||pmtu_df=1;;
  esac
  [ "$pmtu_mode" != udp ]||pmtu_extra=$((pmtu_af==6?63:51))
 fi
 [ ! -f "$root/pmtu-relays" ]||! grep -Fxq "${3%:*}" "$root/pmtu-relays"||pmtu_df=0
 case $pmtu_hop in *:*) set -- -inet6 "$pmtu_hop";pmtu_overhead=48;;*) set -- -inet "$pmtu_hop";pmtu_overhead=28;;esac
 case $pmtu_mode in
 udp)
 /sbin/route -n get "$@" >"$root/pmtu.route" 2>/dev/null||return 0
 pmtu_if=$(awk '$1=="interface:"{print $2}' "$root/pmtu.route")
 case $pmtu_if in ''|-*|*[!a-zA-Z0-9._-]*) return 0;;esac
 pmtu_limit=$(/sbin/ifconfig "$pmtu_if"|awk 'NR==1{for(i=1;i<NF;i++)if($i=="mtu")print $(i+1)}')
 ;;
 tcp|tls) pmtu_limit=65535;pmtu_overhead=$((pmtu_af==6?48:28));;
 *) return 0;;
 esac
 pmtu_overhead=$((pmtu_overhead+pmtu_extra))
 case $pmtu_limit in ''|*[!0-9]*) return 0;;esac
 pmtu_max=$(((pmtu_limit-pmtu_overhead-37)/4*4))
 [ "$pmtu_max" -ge 36 ]||{ pmtu_max=0;return 0; }
 [ "$pmtu_max" -le 4096 ]||pmtu_max=4096
 pmtu_min=$(((576-pmtu_overhead-37)/4*4));pmtu_base=$((pmtu_min+1200-576))
 [ "$pmtu_base" -le "$pmtu_max" ]||pmtu_base=$pmtu_max
 [ "$pmtu_min" -le "$pmtu_base" ]||pmtu_min=$pmtu_base
}
browser_pmtu_tick() {
 [ -f "$root/channel-established" ]||return 0
 if [ -f "$root/restart-data-paused" ];then
  if [ "${pmtu_bound-0}" -gt 0 ];then channel_event pmtu-off "$(transport_now "$udp_binary")";pmtu_epoch=$((pmtu_epoch+1));pmtu_bound=0;fi
  return 0
 fi
 [ "${pmtu_bound-0}" -ne "$pmtu_epoch" ]||return 0
 if [ "$pmtu_max" -gt 0 ];then
  channel_event pmtu-path "$(transport_now "$udp_binary")" "$pmtu_epoch" "$pmtu_min" "$pmtu_base" "$pmtu_max"
  [ "$pmtu_df" = 1 ]&&[ ! -f "$root/wire-map/failed" ]||channel_event pmtu-off "$(transport_now "$udp_binary")"
 else channel_event pmtu-off "$(transport_now "$udp_binary")";fi
 pmtu_bound=$pmtu_epoch
}
browser_pmtu_wire() {
 pmtu_to=$root/dtls-remote
 [ "${dtls_replacing-no}" != yes ]||return 0
 if [ -f "$root/wire-map/failed" ];then
  if [ "${pmtu_lost-no}" != yes ]&&[ -n "$channel" ];then channel_event pmtu-off "$(transport_now "$udp_binary")";fi
  pmtu_lost=yes;return 0
 fi
 [ "$pmtu_df" = 1 ]&&[ "$wire_id" -gt 0 ]&&[ -f "$root/pmtu.probe" ]||return 0
 read -r probe_epoch probe_token probe_ordinal probe_size <"$root/pmtu.probe"
 [ "$probe_epoch" -eq "$pmtu_epoch" ]&&[ "$probe_ordinal" -eq "$wire_id" ]&&[ "$wire_bytes" -eq "$((probe_size+37))" ]||return 0
 udp_df "$root/dtls-remote" "$root/pmtu.to"||return 1
 pmtu_to=$root/pmtu.to
 channel_event pmtu-wire "$(transport_now "$udp_binary")" "$probe_epoch" "$probe_token" "$((wire_bytes+pmtu_overhead))" 1
}
