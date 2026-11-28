rtc_magnet_mapping() {
	if [ "${RTC_EXPECT_WIRE_MAP-no}" = yes ];then
	    for mapped in "$contact" "$answer";do
	        [ ! -f "$mapped/wire-map/failed" ]
	        if [ "${RTC_TURN-no}" = yes ]&&[ "$mapped" = "$answer" ];then
	            [ ! -f "$mapped/pmtu.probe" ]
	            printf 'PASS: remote relay keeps conservative sender budget in phase %s\n' "$rtc_phase"
	        elif [ "${RTC_EXPECT_PMTU-no}" = yes ];then
	            [ -f "$mapped/pmtu.probe.confirmed" ]
	            cp "$mapped/pmtu.probe.confirmed" "$tracker/pmtu-${mapped##*/}"
	            printf 'PASS: confirmed PMTU %s\n' "$(cat "$mapped/pmtu.probe.confirmed")"
	        fi
	        mapped_count=$(awk '{print $3}' "$mapped/wire-map/state")
	        emitted_count=$(awk '{print $2}' "$mapped/channel.stats")
	        [ "$mapped_count" -eq "$emitted_count" ]
	        printf 'PASS: live DTLS maps %s SCTP messages in phase %s\n' "$mapped_count" "$rtc_phase"
	    done
	fi
 if [ "${RTC_IDENTITY_DOWNLOAD-no}:$rtc_phase" = yes:2 ];then
  [ ! -f "$answer/wire-map/failed" ]||return 1
  identity_records=$(awk '{print $3}' "$answer/wire-map/state")
  identity_emitted=$(awk '{print $2}' "$answer/channel.stats")
  [ "$identity_records" -gt 0 ]&&[ "$identity_records" -lt "$identity_emitted" ]||return 1
  printf '%s %s\n' "$identity_records" "$identity_emitted" >"$tracker/identity-wire-count"
  cp "$answer/channel.stats" "$tracker/identity-final-stats"||return 1
 fi
}
