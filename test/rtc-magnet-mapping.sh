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
}
