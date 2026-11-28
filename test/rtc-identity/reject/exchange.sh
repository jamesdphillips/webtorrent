traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
read -r role <"$contact/dtls-client";sid=0;[ "$role" != no ]||sid=1
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
traffic_roundtrip 1
identity_signal "$contact" 1 identity-offer;traffic_wait "$contact/restart.out.ready"
awk '{if(/^a=fingerprint:sha-256 /){printf "a=fingerprint:sha-256 ";for(i=1;i<=32;i++)printf "%s00",(i==1?"":":");printf "\n"}else print}' "$contact/restart.out.sdp" >"$answer/restart.in.sdp"
identity_signal "$answer" 1 remote-offer;traffic_wait "$answer/restart.out.ready"
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";identity_signal "$contact" 1 remote-answer
reject_limit=$(($(transport_now "$base/clock")+20000))
while :;do
 reject_seen=no
 for reject_root in "$contact" "$answer";do
  [ ! -f "$reject_root/client.status" ]||{ read -r status <"$reject_root/client.status";[ "$status" != 3 ]||reject_seen=yes; }
 done
 [ "$reject_seen" != yes ]||break
 [ "$(transport_now "$base/clock")" -lt "$reject_limit" ];sleep .02
done
for reject_root in "$contact" "$answer";do [ ! -f "$reject_root/dtls-ready" ];[ ! -f "$reject_root/dtls-generation" ];: >"$reject_root/stop";done
od -An -v -tu1 "$answer/fingerprint"|awk '{for(i=1;i<=NF;i++){n++;bad+=($i!=0)}}END{exit !(n==32&&!bad)}'
a_status=0;wait "$left"||a_status=$?;left=
b_status=0;wait "$right"||b_status=$?;right=
case $a_status:$b_status in 0:1|1:0|1:1) ;;*) exit 1;;esac
printf '%s\n' "$a_status" >"$contact/negative-owner.status";printf '%s\n' "$b_status" >"$answer/negative-owner.status"
printf 'PASS: new native DTLS rejects the changed mismatching certificate pin (error3); neither fresh context becomes ready or publishes a generation\n'
