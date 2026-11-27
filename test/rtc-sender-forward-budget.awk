BEGIN{
 for(mode=0;mode<=1;mode++){
  init(mode)
  for(sid=0;sid<64;sid++){channels[sid,"policy"]=2;channels[sid,"value"]=1;queue(sid,1,256)}
  while(aq["unsent"])check(app_pump()>0,"emit all queued stream heads")
  check(tx["count"]==64,"full DATA flight before abandonment")
  now=1;check(pr_send_expire(tx,now)==64,"expire all stream messages")
  check(channel_pmtu_path(1,36,1200,4096),"minimum packet budget")
  previous=9;packets=0
  while(tx["count"]){
   check(app_pump()==1,"one bounded FORWARD prefix")
   n=app_hex(trace[emitted,"hex"],f)
   check(n<=36&&f[13]==(mode?194:192),"correct bounded forward format")
   point=be_get(f,17,4);limit=(mode?2:4)
   check(point>previous&&point-previous<=limit,"prefix advances only past represented streams")
   pairs=(n-20)/(mode?8:4);check(pairs==point-previous,"every skipped stream represented")
   for(j=0;j<pairs;j++){
    sid=be_get(f,21+j*(mode?8:4),2)
    check(!(sid in seen),"each stream reported once");seen[sid]=1
   }
   n=sctp_sack(a,5000,5001,101,point,131072);now++
   check(app_sack(a,n,13)>0,"ACK frees only the emitted prefix")
   previous=point;packets++;check(packets<=32,"bounded continuation")
  }
  check(previous==73&&packets==(mode?32:16)&&!aq["count"]&&!aq["bytes"],"all streams retire without oversize output")
  array_clear(seen)
 }
 print "PASS: production FORWARD and I-FORWARD split64 stream summaries across MTU-sized prefixes ("checks" checks)"
}
