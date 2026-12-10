# Observe normal selected-state audit after the stranger request was processed.
early_post_snapshot(){
 post_limit=$(($(transport_now "$udp_binary")+3000))
 until awk -v probe="$probe_endpoint" '
  $1=="request"&&$4==probe{last=$2;seen=0}
  $1=="selected"&&last!=""&&$2>=last{seen=1}
  END{exit !seen}
 ' "$work/a/events.audit";do
  kill -0 "$left";[ "$(transport_now "$udp_binary")" -lt "$post_limit" ];sleep .025
 done
}
