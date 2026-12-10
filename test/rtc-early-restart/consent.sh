restart_consent_count(){ if [ -f "$1/consent-received" ];then wc -l <"$1/consent-received";else printf '0\n';fi; }
restart_consent_snapshot(){
 for consent_side in a b;do
  cp "$base/$consent_side/consent-path" "$base/$consent_side/consent-snapshot"||return 1
  awk 'NR!=1||NF!=3||$1!~/^[0-9]+$/{bad=1}END{exit bad||NR!=1}' "$base/$consent_side/consent-snapshot"||return 1
 done
}
restart_capture_old_path(){
 capture_limit=$(($(transport_now "$base/clock")+9000))
 until restart_consent_snapshot;do
  [ "$(transport_now "$base/clock")" -lt "$capture_limit" ];sleep .025
 done
 for consent_side in a b;do cut -d' ' -f2- "$base/$consent_side/consent-snapshot" >"$base/$consent_side/old-consent-path";done
}
restart_old_consent(){
 consent_limit=$(($(transport_now "$base/clock")+9000))
 until restart_consent_snapshot;do
  [ "$(transport_now "$base/clock")" -lt "$consent_limit" ];sleep .025
 done
 read -r old_first ignored <"$contact/consent-snapshot"
 read -r old_second ignored <"$answer/consent-snapshot"
 first_count=$(restart_consent_count "$contact");second_count=$(restart_consent_count "$answer")
 while :;do
  if restart_consent_snapshot;then
   for consent_side in a b;do
    cut -d' ' -f2- "$base/$consent_side/consent-snapshot" >"$base/current-consent-path"
    cmp "$base/$consent_side/old-consent-path" "$base/current-consent-path"||return 1
   done
   read -r new_first ignored <"$contact/consent-snapshot"
   read -r new_second ignored <"$answer/consent-snapshot"
   if [ "$new_first" -gt "$old_first" ]&&[ "$new_second" -gt "$old_second" ];then break;fi
  fi
  [ "$(transport_now "$base/clock")" -lt "$consent_limit" ]||{ printf 'FAIL: old consent lease did not renew during restart\n' >&2;return 1; }
  traffic_unchanged;sleep .025
 done
 printf '%s %s %s %s %s %s %s\n' "$1" "$old_first" "$new_first" "$old_second" "$new_second" "$first_count" "$second_count" >>"$base/old-consent-proof"
}
