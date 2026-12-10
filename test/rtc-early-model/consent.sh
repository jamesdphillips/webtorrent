for transport in udp tcp;do
 for context in current old;do
  model_open
  local_base=4:7f000001:8000:0;source=4:7f000001:9000:0
  expect READY init 0 controlled 8000000000000000 ownfrag "$model_password" peerfrag
  if [ "$transport" = udp ];then
   expect 'CANDIDATE 1' local 1 1 "$local_base" "$local_base" 2130706431 L host
   expect SELECTED fixture-selected "$local_base" "$source" -
   command=request;[ "$context" != old ]||command=old-request
  else
   expect 'CANDIDATE 1' local 1 1 "$local_base" "$local_base" 2130706431 L host passive
   expect 'TCP-OPEN 1' tcp-open 1 passive "$local_base" "$source"
   expect 'TCP-READY 1' tcp-ready 1 "$local_base"
   expect SELECTED fixture-selected "$local_base" "$source" 1
   command=tcp-request;[ "$context" != old ]||command=tcp-old-request
  fi
  if [ "$context" = old ];then expect 'RESTARTED 2' restart "$now" newfrag "$new_password" newpeer;fi
  expect EXPIRED fixture-expire
  send_password=$model_password;receive_password=$model_password
  model_request ownfrag:peerfrag none 8000000000000000 0 0 0
  model_send "$command" 'REPLY 0'
  expect LEASE fixture-lease
  expect SAVED fixture-save
  [ "$context" != old ]||expect OLD-SAVED fixture-old-save
  for stranger_tie in 0000000000000000 ffffffffffffffff;do
   model_request ownfrag:stranger controlled "$stranger_tie" 0 1 0
   model_send "$command" 'REPLY 0'
   expect SAME fixture-same
   [ "$context" != old ]||expect OLD-SAME fixture-old-same
  done
  model_request ownfrag:stranger controlling ffffffffffffffff 0 1 0
  model_send "$command" 'REPLY 0'
  pair_count=1;[ "$context" != old ]||pair_count=0
  expect ADMISSION fixture-admission "$pair_count"
  expect LEASE fixture-lease
  if [ "$context" = old ];then
   expect SAVED fixture-save
   model_request ownfrag:peerfrag controlled ffffffffffffffff 0 1 0
   model_send "$command" 'REPLY 487'
   model_request ownfrag:peerfrag controlled 0000000000000000 0 1 0
   model_send "$command" 'REPLY 0'
   expect SAME fixture-same
   expect LEASE fixture-lease
  fi
  model_request ownfrag:stranger none 8000000000000000 0 0 0
  model_send "$command" 'REPLY 0'
  expect LEASE fixture-lease
  early_sign "$root/unsigned" wrongpassword00000000000000 "$root/badmac"
  if ice_auth "$model_password" <"$root/badmac" >"$root/rejected";then exit 1;fi
  [ ! -s "$root/rejected" ]
  model_request wronglocal:peerfrag none 8000000000000000 0 0 0
  model_send "$command" 'REPLY 401'
  expect LEASE fixture-lease
  model_request ownfrag:peerfrag none 8000000000000000 0 0 1
  model_send "$command" 'REPLY 420'
  expect LEASE fixture-lease
  model_request ownfrag:peerfrag none 8000000000000000 0 1 0
  model_send "$command" 'REPLY 400'
  expect LEASE fixture-lease
  if [ "$transport" = udp ];then
   source=4:7f000001:9001:0
   model_request ownfrag:peerfrag none 8000000000000000 0 0 0
   result='REPLY 400';[ "$context" != old ]||result=IGNORE
   model_send "$command" "$result"
   source=4:7f000001:9000:0
   expect RETIRED fixture-retire
  else
   expect 'TCP-CLOSED 1' tcp-lost "$now" 1
  fi
  model_send "$command" IGNORE
  model_close
 done
done
