browser_restart_early_peer() {
 read -r stage_remote <"$restart_stage/ufrag"&&read -r stage_lite <"$restart_stage/ice-lite"||return 1
 ice_event stage-peer "$stage_remote" "$stage_lite"||return 1
 [ "$event" = STAGED ]
}
browser_restart_early_open() {
 read -r staged_ufrag staged_password <"$restart_stage/gather/credentials"||return 1
 ice_event stage-init "$staged_ufrag" "$staged_password"||return 1
 [ "$event" = STAGED ]||return 1
 while read -r stage_id stage_base stage_priority stage_foundation stage_tcp;do
  ice_event stage-own 1 1 "$stage_base" "${stage_tcp:--}"||return 1
  [ "$event" = STAGED ]||return 1
 done <"$restart_stage/new-bases"
 [ ! -f "$restart_stage/ufrag" ]||browser_restart_early_peer
}
