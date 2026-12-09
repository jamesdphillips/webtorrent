set -eu
root=$1;owner=$2;held=;stage=attach;last=-1000
. "$LIB_DIR/core/clock.sh"
copy_state(){
 target=$1;mkdir -p "$target"
 for item in owner.status owner.phase stream.status channel.stats app.metrics component.status owner.log transport.log stream.log agent.error output events.audit transcript consent-received consent-sent consent-ended client.status dtls-info channel.log channel.status channel.out pmtu.probe pmtu.route selected;do
  [ ! -f "$held/$item" ]||tail -c 8192 "$held/$item" >"$target/$item" 2>/dev/null||:
 done
 for item in stream/shutdown-complete dtls-drained release-timeout consent-started channel-established;do
  [ ! -f "$held/$item" ]||printf '%s\n' "$item" >>"$target/markers"
 done
 for base in "$held"/base[0-9]*;do
  [ -d "$base" ]||continue
  name=${base##*/};mkdir -p "$target/$name"
  for file in consent-until consent-stopped consent-required actors owner-pid writer-stopped reader-stopped;do
   [ ! -f "$base/$file" ]||tail -c 4096 "$base/$file" >"$target/$name/$file" 2>/dev/null||:
  done
  [ ! -f "$held/$name.log" ]||tail -c 4096 "$held/$name.log" >"$target/$name/log" 2>/dev/null||:
 done
}
clean(){
 result=$?;trap - 0
 printf '%s %s\n' "$result" "$stage" >"$root/observer.status"
 if [ -n "$held" ];then
  [ "$result" = 0 ]||copy_state "$root/native-failure"
  rmdir "$held/app-lock" 2>/dev/null||:
 fi
 exit "$result"
}
trap clean 0
trap 'exit 143' HUP INT TERM
limit=$(($(transport_now "$root/tracker/clock")+540000))
tick(){
 kill -0 "$owner";now=$(transport_now "$root/tracker/clock");[ "$now" -lt "$limit" ]
 if [ -n "$held" ]&&[ "$((now-last))" -ge 1000 ];then
  copy_state "$root/native-live";last=$now
 fi
 sleep .025
}
contact=
while [ -z "$held" ];do
 for contact in "$root/seed-tmp"/webtorrent-info.*/rtc-seed-trackers/*/peers/*;do
  [ -f "$contact/seed-attached" ]||continue
  if mkdir "$contact/app-lock" 2>/dev/null;then held=$contact;break;fi
 done
 [ -n "$held" ]||tick
done
printf '%s\n' "$held" >"$root/native-path"
{
 cat "$held/owner" "$held/stream.owner"
 find "$held" -type f \( -name actors -o -name dtls-actors \) -exec cat {} \;
} | awk 'NF==1&&$1~/^[0-9]+$/&&$1>1' | LC_ALL=C sort -u >"$root/native-actors"
: >"$root/native-record-held"
stage=wait-native
until [ -s "$held/owner.status" ];do tick;done
copy_state "$root/native-proof"
stage=check-native
[ "$(cat "$held/owner.status")" = 0 ]
[ -f "$held/stream/shutdown-complete" ]
awk '$7=="CLOSED"{ok=1}END{exit !ok}' "$held/channel.stats"
awk '$1==0&&$2==0&&$3==0&&$4==0&&$5==0&&$6==0&&$8==0&&$9==0&&$10==0&&$21==1&&$22==1&&$23==0&&$24==0&&$25==0{ok=1}END{exit !ok}' "$held/app.metrics"
: >"$root/native-proof/shutdown-complete"
stage=retire
retired=$held;rmdir "$held/app-lock";held=
until [ ! -e "$retired" ];do tick;done
while read -r actor;do
 if kill -0 "$actor" 2>/dev/null;then printf 'Live owned actor %s\n' "$actor" >&2;exit 1;fi
done <"$root/native-actors"
: >"$root/native-complete"
stage=complete
