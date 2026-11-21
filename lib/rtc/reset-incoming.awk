function sr_contains(s,prefix,sid,    i){
	if(!s[prefix"-count"])return 1
	for(i=1;i<=s[prefix"-count"];i++)if(s[prefix"-id",i]==sid)return 1
	return 0
}
function sr_covered(s,d,k,    i,j,found){
	if(s["type"]!=13||!s["wire-size"]||(!s["pending"]&&!(s["complete"]&&s["result"]<=1)))return 0
	if(!s["count"])return 1
	if(!d[k,"count"])return 0
	for(i=1;i<=d[k,"count"];i++){
		found=0;for(j=1;j<=s["count"];j++)if(s["id",j]==d[k,i])found=1
		if(!found)return 0
	}
	return 1
}
function sr_peer_blocked(s,sid){return s["want-pending"]&&sr_contains(s,"want",sid)}
function sr_hold(s,sid,tsn,    delta){
	delta=(tsn-s["receive-last"]+4294967296)%4294967296
	return s["receive-pending"]&&delta>0&&delta<2147483648&&sr_contains(s,"receive",sid)
}
function sr_receive_ready(s,cum){return s["receive-pending"]&&sr_uint(cum,4294967295)&&(cum-s["receive-last"]+4294967296)%4294967296<2147483648}
# The caller has drained old messages and applied incoming SSN=0 before commit.
function sr_receive_done(s,cum){
	if(!sr_receive_ready(s,cum))return 0
	s["peer-cache",s["receive-index"],"result"]=1;s["receive-pending"]=0;s["reply-ready"]=1
	return 1
}
# Call only after freezing new SSNs and finishing already-started fragments.
function sr_accept_incoming(s,last,now,rto,    ids,i,k){
	if(!s["want-pending"]||s["pending"]||s["complete"])return 0
	for(i=1;i<=s["want-count"];i++)ids[i]=s["want-id",i]
	if(!sr_begin(s,13,ids,s["want-count"],last,now,rto,s["want-seq"]))return 0
	k=s["want-index"];s["peer-cache",k,"type"]=13;s["peer-cache",k,"seq"]=s["seq"]
	s["peer-cache",k,"response"]=s["want-seq"];s["peer-cache",k,"last"]=last;s["peer-cache",k,"count"]=s["count"]
	for(i=1;i<=s["count"];i++)s["peer-cache",k,i]=s["id",i]
	s["want-pending"]=0;s["peer-local"]=1;s["reply-ready"]=1
	return 1
}
