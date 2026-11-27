tcp_agent_preconsent(){
 printf '\027blocked-before-consent' >"$native/blocked"
 for end in a b;do
  consent_base=$native/$end$round
  read -r send_index <"$consent_base/controller-out"
  cat "$consent_base/peer.address" "$native/blocked" >"$consent_base/out/.next"
  mv "$consent_base/out/.next" "$consent_base/out/$send_index"
  printf '%s\n' "$(((send_index+1)%32))" >"$consent_base/controller-out"
  native_wait "$consent_base/refused" "$listener"
  check "$(cat "$consent_base/refused")" 1 'native writer refuses pre-consent media'
 done
 check "$([ -f "$native/a$round/in/0" ]&&printf yes||printf no)" no 'no unconsented active delivery'
 check "$([ -f "$native/b$round/in/0" ]&&printf yes||printf no)" no 'no unconsented passive delivery'
}
tcp_agent_payload(){
 awk 'BEGIN{for(i=0;i<65535;i++)printf "%c",(i?i%256:23)}' >"$native/media"
 native_transfer "$native/a$round" "$native/b$round" "$native/media" in||return 1
 native_transfer "$native/b$round" "$native/a$round" "$native/media" in||return 1
 printf '%s %s\n' "$round" "$(wc -c <"$native/media")" >>"$native/media-transfers"
 checks=$((checks+2))
}
