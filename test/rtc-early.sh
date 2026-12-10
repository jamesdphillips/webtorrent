# Independent authenticated checks before the actual answer is forwarded.
set -eu
case ${RTC_EARLY_PHASE-answer} in answer|resolve) ;;*) exit 2;;esac
case ${RTC_EARLY_CARRIER-udp} in udp|tcp|relay) ;;*) exit 2;;esac
EARLY_ROOT=$(CDPATH= cd -- "$(dirname "$0")/rtc-early"&&pwd)
. "$EARLY_ROOT/setup.sh"
. "$EARLY_ROOT/exchange.sh"
wrong_nonce=000000000000000000000001
peer_nonce=000000000000000000000002
bad_name_nonce=000000000000000000000003
bad_mac_nonce=000000000000000000000004
post_nonce=000000000000000000000005
early_request "wronglocal:otherpeer" "$bad_name_nonce" "$a_password"
early_probe_send
early_request "$a_ufrag:otherpeer" "$bad_mac_nonce" wrongpassword
early_probe_send
# Before answer, only the local credential half is known. This request must
# receive a reply, yet must never enter the finalized mismatching checklist.
early_request "$a_ufrag:otherpeer" "$wrong_nonce" "$a_password"
early_probe_send
early_probe_reply "$wrong_nonce"
[ ! -f "$work/a/remote-answer-ready" ]
if [ "${RTC_EARLY_PHASE-answer}" = resolve ];then . "$EARLY_ROOT/resolve.sh";early_dns_hold;fi
early_request "$a_ufrag:$b_ufrag" "$peer_nonce" "$a_password"
early_peer_send
early_peer_reply "$peer_nonce"
if [ "${RTC_EARLY_PHASE-answer}" = answer ];then
 [ ! -f "$work/a/remote-answer-ready" ]
 cp "$work/b/answer.sdp" "$work/a/answer.sdp";: >"$work/a/remote-answer-ready"
else
 [ ! -f "$work/a/remote-ready" ];: >"$work/dns-release"
fi
early_assert_replay
early_counts
printf 'PASS: immediate authenticated %s responses during %s wait, deferred matching replay, other-peer exclusion and established pair (%s)\n' "${RTC_EARLY_CARRIER-udp}" "${RTC_EARLY_PHASE-answer}" "$peer_shell"
