function pr_send_advance(s,    i,id,point){
	if(!s["pr"])return
	if(("forward-sent" in s)&&u32_delta(s["ack"],s["forward-sent"])<2147483648)delete s["forward-sent"]
	point=s["ack"]
	for(i=0;i<s["count"];i++){id=(s["head"]+i)%64;if(!s[id,"abandoned"])break;point=s[id,"tsn"]}
	if(point==s["ack"]){delete s["forward"];s["forward-pending"]=0}
	else{s["forward"]=point;s["forward-pending"]=1}
}
# Never acknowledge a skipped terminal marker before its FORWARD was emitted.
function pr_send_tsn_safe(s,tsn,    offset,id){
	offset=u32_delta(tsn,s["ack"])
	if(offset<1||offset>s["count"])return 1
	id=(s["head"]+offset-1)%64
	return !s[id,"virtual"]||(("forward-sent" in s)&&u32_delta(s["forward-sent"],tsn)<2147483648)
}
function pr_send_ack_safe(s,cum,g,ng,    i,id,offset,delta){
	delta=u32_delta(cum,s["ack"])
	for(i=0;i<s["count"];i++){
		id=(s["head"]+i)%64;offset=i+1
		if(s[id,"virtual"]&&(offset<=delta||sctp_send_gapped(g,ng,offset-delta))){
			if(!pr_send_tsn_safe(s,s[id,"tsn"]))return 0
		}
	}
	return 1
}
# Returns a complete packet or zero. Retry timing is shared with DATA's T3.
function pr_send_emit(s,r,source,dest,tag,now,budget,    i,id,m,sid,point,pairs,seq,n,key,width,ids,unordered){
	if(!sctp_send_time(s,now)||!s["forward-pending"]||!("forward" in s)||budget<20||budget>4096||budget!=int(budget))return 0
	point=s["ack"];width=(s["idata"]?8:4)
	for(i=0;i<s["count"];i++){
		id=(s["head"]+i)%64;if(!s[id,"abandoned"])break
		m=s[id,"message"];sid=s["m",m,"sid"]
		if(s["idata"]||s["m",m,"ordered"]){
			key=sid (s["idata"]?SUBSEP !s["m",m,"ordered"]:"")
			if(!(key in seq)){if(20+width*(pairs+1)>budget)break;pairs++}
			seq[key]=s["m",m,"seq"];ids[key]=sid;unordered[key]=!s["m",m,"ordered"]
		}
		point=s[id,"tsn"]
	}
	if(point==s["ack"]||!sctp_init(r,source,dest,tag,point))return 0
	n=20+width*pairs;for(i=13;i<=n;i++)r[i]=0
	be_put(r,5,tag,4);r[13]=(s["idata"]?194:192);be_put(r,15,n-12,2);be_put(r,17,point,4)
	i=21;for(key in seq){be_put(r,i,ids[key],2);if(s["idata"])be_put(r,i+2,unordered[key],2);be_put(r,i+width/2,seq[key],width/2);i+=width}
	sctp_checksum(r,n);s["clock"]=now;s["forward-sent"]=point;s["forward-pending"]=0
	if(!s["due"])s["due"]=now+s["rto"]
	s["forward-emissions"]++
	return n
}
