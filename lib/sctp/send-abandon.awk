function pr_send_window(s,    i,id,left){
	for(i=0;i<s["count"];i++){id=(s["head"]+i)%64;if(!s[id,"gap"]&&!s[id,"marked"]&&!s[id,"abandoned"])left+=s[id,"size"]}
	s["window"]=(s["advertised"]>left?s["advertised"]-left:0)
}
function pr_send_cancel(s,m,now,    i,id){
	if(!sctp_send_time(s,now)||!(("m",m,"policy") in s)||!s["m",m,"policy"]||s["m",m,"cancelled"]||(s["m",m,"finished"]&&!s["m",m,"issued"]))return 0
	s["clock"]=now;s["m",m,"cancelled"]=1
	for(i=0;i<s["count"];i++){
		id=(s["head"]+i)%64
		if(!s[id,"bound"]||s[id,"message"]!=m)continue
		s[id,"abandoned"]=1;s[id,"credited"]=1
		if(s[id,"inflight"]){s["flight"]-=s[id,"wire"];s[id,"inflight"]=0}
		if(s[id,"marked"]){s["marked"]--;s[id,"marked"]=0}
		if(("sample" in s)&&s["sample"]==id)delete s["sample"]
	}
	if(!s["m",m,"started"])s["m",m,"finished"]=1
	else if(!s["m",m,"finished"]){s["m",m,"tail"]=1;if(!s["idata"])s["tail-message"]=m+1}
	pr_send_tail(s);pr_send_window(s);pr_send_advance(s)
	if(!s["marked"])s["fast-allow"]=0
	return 1
}
# Reserve a never-transmitted skipped terminal TSN for an unfinished message.
function pr_send_tail(s,    m,id,added){
	while(s["count"]<64){
	if(s["idata"]){for(m=0;m<128;m++)if((("m",m,"tail") in s)&&s["m",m,"tail"])break;if(m==128)break}
	else{if(!s["tail-message"])break;m=s["tail-message"]-1}
	id=(s["tail"]+1)%64;s["tail"]=id;s["count"]++;s["active"]=1
	s[id,"tsn"]=s["next"];s["next"]=(s["next"]+1)%4294967296
	s[id,"size"]=s[id,"wire"]=0;s[id,"abandoned"]=s[id,"virtual"]=s[id,"credited"]=s[id,"bound"]=1
	s[id,"message"]=m;s["m",m,"issued"]++;s["m",m,"finished"]=1;s["m",m,"tail"]=0
	s["tail-message"]=0;delete s["building" (s["idata"]?SUBSEP s["m",m,"sid"]:"")]
	if(s["count"]>s["peak"])s["peak"]=s["count"]
	added++
	}
	return added
}
function pr_send_expire(s,now,    m,count){
	if(!sctp_send_time(s,now))return -1
	s["clock"]=now
	for(m=0;m<128;m++)if(("m",m,"policy") in s)if(pr_send_expired(s,m,now))count+=pr_send_cancel(s,m,now)
	return count
}
function pr_send_retry(s,slot,now,    m){
	if(!sctp_send_time(s,now)||slot!=sctp_send_retry_slot(s)||slot<0)return 0
	if(s[slot,"bound"]){
		m=s[slot,"message"]
		if(pr_send_expired(s,m,now)||(s["m",m,"policy"]==1&&s[slot,"attempts"]>=s["m",m,"value"])){
			pr_send_cancel(s,m,now);return 2
		}
	}
	return sctp_send_retry(s,slot,now)
}
function pr_send_tick(s,now){if(pr_send_expire(s,now)<0)return -1;return sctp_send_tick(s,now)}
