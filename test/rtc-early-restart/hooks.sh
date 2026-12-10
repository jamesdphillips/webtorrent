. "$EARLY_RESTART_ROOT/probe.sh"
. "$EARLY_RESTART_ROOT/resolve.sh"
. "$EARLY_RESTART_ROOT/consent.sh"
. "$EARLY_RESTART_ROOT/cleanup.sh"
if [ "$RTC_TRAFFIC_CARRIER" = udp ];then . "$EARLY_RESTART_ROOT/udp-sdp.sh";fi
early_restart_offer(){
 restart_probe_open
 restart_capture_old_path
 [ ! -f "$contact/restart1/remote.sdp" ]
 restart_probe_request otherpeer 010000000000000000000001
 [ ! -f "$contact/restart1/remote.sdp" ]
 restart_old_consent staged-await-answer
 traffic_roundtrip 21
}
early_restart_answer(){
 matching_remote=$(sed -n 's/^a=ice-ufrag://p' "$answer/restart.out.sdp")
 restart_probe_request "$matching_remote" 010000000000000000000002
 [ ! -f "$contact/restart1/remote.sdp" ]
 : >"$base/new-reply-hold"
 restart_dns_hold
}
early_restart_checking(){
 traffic_wait "$base/restart-dns-held"
 [ ! -f "$contact/restart1/gather/remote-ready" ]
 restart_probe_request "$matching_remote" 010000000000000000000003
 restart_old_consent staged-dns
 traffic_roundtrip 22
 [ ! -f "$contact/restart1/gather/remote-ready" ]
 : >"$base/restart-dns-release"
 traffic_wait "$base/new-reply-held"
 [ ! -f "$contact/restart.done" ]
 restart_old_consent postapply-preselection
 [ ! -f "$contact/restart.done" ]
 traffic_roundtrip 31
 rm "$base/new-reply-hold"
}
