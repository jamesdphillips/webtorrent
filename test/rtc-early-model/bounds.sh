model_open
expect READY init 0 controlled 8000000000000000 oldfrag "$model_password" oldpeer
expect STAGED stage-init newfrag "$new_password"
expect STAGED stage-own 1 1 "$local_base" -
expect STAGED stage-peer 000123 0
expect INVALID stage-peer 0123 0
expect STAGED stage-drop
expect STAGED stage-init newfrag "$new_password"
expect STAGED stage-own 1 1 "$local_base" -
expect STAGED stage-peer peerfrag 0
index=1
while [ "$index" -le 256 ];do
 result=STAGED;[ "$index" != 256 ]||result=INVALID
 expect "$result" stage-own 1 1 "4:7f000001:$((10000+index)):0" -
 index=$((index+1))
done
send_password=$new_password;receive_password=$new_password
index=1
while [ "$index" -le 65 ];do
 source=4:7f000001:$((9100+index)):0
 model_request newfrag:peerfrag controlling ffffffffffffffff 0 1 0
 result='REPLY 0';[ "$index" != 65 ]||result=IGNORE
 model_send stage-request "$result"
 index=$((index+1))
done
expect QUEUE fixture-queue 64 controlled 0
expect 'RESTARTED 2' restart "$now" newfrag "$new_password" peerfrag
expect 'CANDIDATE 1' local 1 1 "$local_base" "$local_base" 2130706431 L host
source=4:7f000001:9101:0
expect 'CANDIDATE 1' remote 1 1 "$source" "$source" 2130706431 R host
expect STAGED stage-adopt
expect 'FORMED 64' start 100
expect LEARNED fixture-learned 64 64 controlled
model_close
for mismatch in fragment password;do
 model_open
 expect READY init 0 controlled 8000000000000000 oldfrag "$model_password" oldpeer
 expect STAGED stage-init 000123 "$new_password"
 actual_ufrag=000123;actual_password=$new_password
 case $mismatch in fragment) actual_ufrag=0123;;password) actual_password=otherpassword00000000000000;;esac
 expect 'RESTARTED 2' restart "$now" "$actual_ufrag" "$actual_password" peerfrag
 expect INVALID stage-adopt
 model_close
done
