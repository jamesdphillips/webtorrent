. "$(dirname "$0")/stun-fixture.sh"
. "$LIB_DIR/core/children.sh"
owner= reply= filter= crypto=
clean(){
 result=$?;trap '' HUP INT TERM
 [ -z "$crypto" ]||kill -KILL "$crypto" 2>/dev/null||:
 stop_children "$owner" "$reply" "$filter"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'Responder cancellation files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
sed -n '1p' "$work/vectors"|awk '{for(i=2;i<=NF;i++)printf "%c",$i}' >"$work/input"
for runner in dash /bin/sh;do
 name=dash;[ "$runner" != /bin/sh ]||name=system
 dir=$work/$name;mkdir "$dir" "$dir/bin" "$dir/temp";mkfifo "$dir/hold"
 printf '#!/bin/sh\necho "$$" >"$ICE_PROBE/crypto"\nIFS= read -r hold <&8\n' >"$dir/bin/openssl"
 chmod 755 "$dir/bin/openssl"
 ICE_PROBE=$dir TMPDIR=$dir/temp PATH=$dir/bin:$PATH "$runner" -c '
  exec 8<>"$1/hold"
  "$2" "$3/script/reply-stun" evtj:h6vY VOkJxbRl1RmTxUk/WvJxBt 192.0.2.1 32853 <"$4/input" >"$1/output" &child=$!
  echo "$child" >"$1/reply"
  wait "$child";echo "$?" >"$1/status"
  IFS= read -r hold <&8
 ' owner "$dir" "$runner" "$PWD" "$work" >"$dir/owner.log" 2>&1 &owner=$!
 tries=0
 until [ -s "$dir/crypto" ];do tries=$((tries+1));[ "$tries" -lt 300 ];kill -0 "$owner";sleep .01;done
 reply=$(cat "$dir/reply");crypto=$(cat "$dir/crypto")
 filter=$(ps -o ppid= -p "$crypto"|tr -d ' ')
 lineage=;ancestor=$filter;depth=0
 while [ "$ancestor" != "$reply" ];do
  lineage="$lineage $ancestor";depth=$((depth+1));[ "$depth" -le 8 ]
  ancestor=$(ps -o ppid= -p "$ancestor"|tr -d ' ')
  case $ancestor in ''|*[!0-9]*|0|1) exit 1;;esac
 done
 actors=$(ps -axo pid=,ppid=|awk -v pid="$filter" '$2==pid{print $1}')
 kill -STOP "$crypto"
 tries=0
 until find "$dir/temp" -name job -type f -exec cat {} \;|grep -qx "$crypto";do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
 : >"$dir/term-sent";kill -TERM "$reply"
 tries=0
 while :;do
  live=no
  for actor in "$reply" "$filter" "$crypto" $actors $lineage;do if kill -0 "$actor" 2>/dev/null;then live=yes;fi;done
  [ "$(find "$dir/temp" -type d|wc -l)" -eq 1 ]||live=yes
  [ "$live" = yes ]||break
  tries=$((tries+1));[ "$tries" -lt 60 ]||{ printf 'FAIL: public responder did not retire its paused MAC\n' >&2;exit 1; };sleep .1
 done
 reply=;filter=;crypto=
 kill -0 "$owner";[ "$(cat "$dir/status")" = 143 ];[ ! -s "$dir/output" ]
 stop_children "$owner";owner=
 printf 'PASS: %s public responder TERM retires paused MAC, guards and temporary trees; caller remains alive\n' "$runner"
done
