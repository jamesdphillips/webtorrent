set -eu
LIB_DIR=$PWD/lib;ICE_ROOT=${TCP_AGENT_RUNTIME-$LIB_DIR/rtc};export LIB_DIR ICE_ROOT
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/ice/packet.sh"
. "$ICE_ROOT/multi-helper.sh"
work=$(mktemp -d /private/tmp/webtorrent-tcp-agents.XXXXXXXX)
apid= bpid= checks=0 nonce_index=0
clean(){
 code=$?;trap '' HUP INT TERM
 if command -v tcp_agent_native_clean >/dev/null 2>&1;then tcp_agent_native_clean "$code";fi
 stop_children "$apid" "$bpid";exec 5>&- 8>&- 9>&-
 if [ "$code" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'TCP controller files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
mkdir "$work/a" "$work/b";mkfifo "$work/a/events" "$work/b/events"
exec 8<>"$work/a/events" 9<>"$work/b/events"
for side in a b;do
 root=$work/$side
 ice_multi_awk -v output="$root/output" -v ready="$root/ready" -f "$ICE_ROOT/multi-agent.awk" \
  <"$root/events" 8>&- 9>&- >"$root/stdout" 2>"$root/error" & child=$!
 case $side in a) apid=$child;;b) bpid=$child;;esac
done
check(){ checks=$((checks+1));[ "$1" = "$2" ]||{ printf 'FAIL: %s: %s != %s\n' "$3" "$1" "$2" >&2;exit 1; }; }
rpc(){
 side=$1;shift;root=$work/$side
 case $side in a) agent=$apid;exec 5>&8;;b) agent=$bpid;exec 5>&9;;esac
 rpc_command=$1
 case $rpc_command in init|send|bind|receive|request|tcp-receive|tcp-request|tcp-old-receive|tcp-old-request|old-receive|old-request|tcp-lost|path-valid|consent-start|consent-state|consent-send|restart|restart-commit)
  shift;rpc_time=$1;shift;set -- "$rpc_command" "$((rpc_time+${TCP_TIME_OFFSET-0}))" "$@";;
 esac
 ice_event "$@"
 if [ "${TCP_AGENT_NATIVE-no}" = yes ];then tcp_agent_consent_note "$side";fi
}
. test/ice-tcp/agent-packets.sh
cycle(){
 cycle_at=$1
 send_check a "$cycle_at";request b "$((cycle_at+1))" "$message" "$b_password";response a "$((cycle_at+2))" "$reply_hex" "$b_password"
 send_check b "$((cycle_at+50))";request a "$((cycle_at+51))" "$message" "$a_password";response b "$((cycle_at+52))" "$reply_hex" "$a_password"
 if [ "$a_role" = controlling ];then
  send_check a "$((cycle_at+100))";request b "$((cycle_at+101))" "$message" "$b_password";response a "$((cycle_at+102))" "$reply_hex" "$b_password"
 else
  send_check b "$((cycle_at+100))";request a "$((cycle_at+101))" "$message" "$a_password";response b "$((cycle_at+102))" "$reply_hex" "$a_password"
 fi
 for side in a b;do rpc "$side" selected 1 1;check "$event" TCP-PATH 'selected TCP path';done
}
