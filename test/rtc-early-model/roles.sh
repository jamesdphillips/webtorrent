model_open
expect READY init 0 controlled 8000000000000000 oldfrag "$model_password" oldpeer
expect 'CANDIDATE 1' local 1 1 "$local_base" "$local_base" 2130706431 L host
expect 'CANDIDATE 1' remote 1 1 "$source" "$source" 2130706431 R host
expect 'FORMED 1' start 100
expect SAVED fixture-save
local_base=4:7f000001:8100:0
expect STAGED stage-init newfrag "$new_password"
expect STAGED stage-own 1 1 "$local_base" -
send_password=$new_password;receive_password=$new_password
model_request newfrag:stranger controlled ffffffffffffffff 0 1 0
local_base=4:7f000001:8101:0
model_send stage-request IGNORE
local_base=4:7f000001:8100:0
model_send stage-request 'REPLY 487'
model_request newfrag:stranger controlled 0000000000000000 0 1 0
model_send stage-request 'REPLY 0'
expect QUEUE fixture-queue 1 controlling 0
expect STAGED stage-peer peerfrag 0
model_request newfrag:peerfrag controlling ffffffffffffffff 1 1 0
model_send stage-request 'REPLY 0'
source=4:7f000001:9001:0
model_send stage-request 'REPLY 400'
expect QUEUE fixture-queue 2 controlled -
# Once bound, strangers get replies without changing role, clock or nominations.
expect STAGE-SAVED fixture-stage-save
for stranger_tie in 0000000000000000 ffffffffffffffff;do
 model_request newfrag:stranger controlled "$stranger_tie" 0 1 0
 model_send stage-request 'REPLY 0'
 expect STAGE-SAME fixture-stage-same
done
source=4:7f000001:9000:0
# A matching peer still repairs roles and clears earlier nominations.
model_request newfrag:peerfrag controlled 0000000000000000 0 1 0
model_send stage-request 'REPLY 0'
last_matching_now=$now
expect QUEUE fixture-queue 2 controlling 0
expect STAGE-SAVED fixture-stage-save
for stranger_tie in 0000000000000000 ffffffffffffffff;do
 model_request newfrag:stranger controlling "$stranger_tie" 0 1 0
 model_send stage-request 'REPLY 0'
 expect STAGE-SAME fixture-stage-same
done
saved_now=$now
for invalid_now in "$((last_matching_now-1))" -1 1.5 bad 9007199254740992;do
 now=$invalid_now;model_send stage-request IGNORE
 expect STAGE-SAME fixture-stage-same
done
now=$saved_now
expect SAME fixture-same
expect 'RESTARTED 2' restart "$now" newfrag "$new_password" peerfrag
expect 'CANDIDATE 1' local 1 1 "$local_base" "$local_base" 2130706431 L host
source=4:7f000001:9000:0
expect 'CANDIDATE 1' remote 1 1 "$source" "$source" 2130706431 R host
expect STAGED stage-adopt
expect 'FORMED 1' start 100
expect LEARNED fixture-learned 1 1 controlling
model_close
. "$MODEL_ROOT/bounds.sh"
