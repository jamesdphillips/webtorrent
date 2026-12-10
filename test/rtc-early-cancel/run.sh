set -eu
case ${RTC_EARLY_PHASE-answer} in answer|resolve) ;;*) exit 2;;esac
case ${CANCEL_KIND-stop} in stop|release|term|death|agent) ;;*) exit 2;;esac
project=${RTC_PROJECT-$PWD}
EARLY_ROOT=$project/test/rtc-early
. "$EARLY_ROOT/setup.sh"
. "$EARLY_ROOT/exchange.sh"
. "$project/test/rtc-early-cancel/owners.sh"
owned_resolver=;turn_job=${turn_job-}
trap cancel_clean 0
wrong_nonce=000000000000000000000001
peer_nonce=000000000000000000000002
bad_name_nonce=000000000000000000000003
bad_mac_nonce=000000000000000000000004
early_request "$a_ufrag:otherpeer" "$wrong_nonce" "$a_password"
early_probe_send;early_probe_reply "$wrong_nonce"
if [ "${RTC_EARLY_PHASE-answer}" = resolve ];then
 . "$EARLY_ROOT/resolve.sh";early_dns_hold
 early_request "$a_ufrag:$b_ufrag" "$peer_nonce" "$a_password"
 early_peer_send;early_peer_reply "$peer_nonce"
fi
cancel_snapshot
expected=1
case ${CANCEL_KIND-stop} in
 stop) : >"$work/a/stop";;
 release) : >"$work/a/release";;
 term) kill -TERM "$left";expected=143;;
 death) kill -KILL "$left";expected=137;;
 agent)
  owned_agent=$(awk -v parent="$left" -v module="$LIB_DIR/ice/check/pairs.awk" '$2==parent&&index($0,module){print $1}' "$work/ps.before")
  case $owned_agent in ''|*[!0-9]*) exit 1;;esac
  [ "$(ps -p "$owned_agent" -o ppid=|tr -d ' ')" = "$left" ]
  [ "$(cancel_start "$owned_agent")" = "$(ps -p "$owned_agent" -o lstart=|awk '{$1=$1;print}')" ]
  owned_agent_command=$(ps -ww -p "$owned_agent" -o command=)
  case $owned_agent_command in *"$LIB_DIR/ice/check/pairs.awk"*) ;;*) exit 1;;esac
  kill -TERM "$owned_agent";;
esac
cancel_limit=$(($(transport_now "$udp_binary")+5000))
while kill -0 "$left" 2>/dev/null;do
 [ "$(transport_now "$udp_binary")" -lt "$cancel_limit" ]||{ printf 'FAIL: parent did not stop after owned cancellation\n' >&2;exit 1; }
 sleep .025
done
status=0;wait "$left"||status=$?;left=
[ "$status" = "$expected" ]
cancel_retired
stop_children "$right" "$probe_job";right=;probe_job=
udp_close
printf 'PASS: early %s %s retires all owned descendants (%s,%s)\n' "${RTC_EARLY_PHASE-answer}" "${CANCEL_KIND-stop}" "${RTC_EARLY_CARRIER-udp}" "$peer_shell"
