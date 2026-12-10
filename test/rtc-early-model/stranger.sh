# Role repair belongs only to the bound remote fragment, in every namespace.
for transport in udp tcp;do
 for context in current staged old;do
  for own_role in controlling controlled;do
   model_open
   local_base=4:7f000001:8000:0;source=4:7f000001:9000:0
   expect READY init 0 "$own_role" 8000000000000000 ownfrag "$model_password" peerfrag
   initial_transport=$transport;[ "$context" != staged ]||initial_transport=udp
   if [ "$initial_transport" = tcp ];then
    expect 'CANDIDATE 1' local 1 1 "$local_base" "$local_base" 2130706431 L host passive
    expect 'TCP-OPEN 1' tcp-open 1 passive "$local_base" "$source"
    expect 'TCP-READY 1' tcp-ready 1 "$local_base"
    expect SELECTED fixture-selected "$local_base" "$source" 1
   else
    expect 'CANDIDATE 1' local 1 1 "$local_base" "$local_base" 2130706431 L host
    expect SELECTED fixture-selected "$local_base" "$source" -
   fi
   expect LIVE fixture-live-consent "$now"
   recipient=ownfrag;send_password=$model_password;receive_password=$model_password
   command=request;[ "$transport" != tcp ]||command=tcp-request
   if [ "$context" = staged ];then
    local_base=4:7f000001:8100:0
    expect STAGED stage-init newfrag "$new_password"
    kind=-;[ "$transport" != tcp ]||kind=passive
    expect STAGED stage-own 1 1 "$local_base" "$kind"
    if [ "$transport" = tcp ];then
     expect 'TCP-OPEN 1' tcp-open 1 passive "$local_base" "$source"
     expect 'TCP-READY 1' tcp-ready 1 "$local_base"
    fi
    expect STAGED stage-peer stagepeer 0
    recipient=newfrag;send_password=$new_password;receive_password=$new_password
    command=stage-request;[ "$transport" != tcp ]||command=tcp-stage-request
    peer_role=controlling;nominate=1
    [ "$own_role" != controlling ]||{ peer_role=controlled;nominate=0; }
    model_request newfrag:stagepeer "$peer_role" 8000000000000000 "$nominate" 1 0
    model_send "$command" 'REPLY 0'
   elif [ "$context" = old ];then
    expect 'RESTARTED 2' restart "$now" newfrag "$new_password" newpeer
    command=old-request;[ "$transport" != tcp ]||command=tcp-old-request
   fi
   expect BOUND-SAVED fixture-binding-save
   now=1000000
   for remote_tie in 0000000000000000 ffffffffffffffff;do
    model_request "$recipient:stranger" "$own_role" "$remote_tie" 0 1 0
    model_send "$command" 'REPLY 0'
    expect BOUND-SAME fixture-binding-same
   done
   if [ "$context" != staged ];then
    model_request "$recipient:stranger" none 8000000000000000 0 0 0
    model_send "$command" 'REPLY 0'
    expect BOUND-SAME fixture-binding-same
   fi
   printf 'PASS: %s %s/%s stranger same-role ties leave roles, nominations, queues and consent unchanged\n' "$transport" "$context" "$own_role"
   model_close
  done
 done
done
