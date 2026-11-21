# 0 ignore, 1 update, 2 offer, 3 correlated answer, 4 tracker failure, -1 bad.
function wt_message(s,t,now,out,    k,hash,peer,id,offer,answer,failure,warning,node,field,code,sdp,temp){
	for(k in out)delete out[k]
	if(!s["ready"]||!wt_uint(now,9007199254690991)||t[1,"type"]!="object")return wt_bad(out,"state/root")
	now+=0
	wt_expire(s,now)
	failure=wt_field(t,1,"failure reason");node=wt_field(t,1,"action")
	if(!node&&failure){
		if(t[failure,"type"]!="string")return wt_bad(out,"failure")
		out["failure"]=t[failure,"value"];return 4
	}
	if(t[node,"type"]!="string"||t[node,"value"]!="616e6e6f756e6365")return wt_bad(out,"action")
	node=wt_field(t,1,"info_hash")
	if(t[node,"type"]!="string"||!(hash=json_id_decode(t[node,"value"])))return wt_bad(out,"hash")
	if(hash!=s["hash"])return 0
	node=wt_field(t,1,"peer_id")
	if(node){
		if(t[node,"type"]!="string"||!(peer=json_id_decode(t[node,"value"])))return wt_bad(out,"peer")
		if(peer==s["self"])return 0
	}
	if(failure){
		if(t[failure,"type"]!="string")return wt_bad(out,"failure")
		out["failure"]=t[failure,"value"];return 4
	}
	warning=wt_field(t,1,"warning message")
	if(warning){if(t[warning,"type"]!="string")return wt_bad(out,"warning");temp["warning"]=t[warning,"value"]}
	split("complete incomplete interval",field," ")
	for(k=1;k<=3;k++){
		node=wt_field(t,1,field[k]);if(!node)continue
		if(t[node,"type"]!="number"||!wt_uint(t[node,"value"],9007199254740991))return wt_bad(out,field[k])
		if(k==3&&t[node,"value"]+0==0)return wt_bad(out,"interval")
		temp[field[k]]=t[node,"value"]+0
	}
	node=wt_field(t,1,"min interval")
	if(node){
		if(t[node,"type"]!="number"||!wt_uint(t[node,"value"],9007199254740991)||t[node,"value"]+0==0)return wt_bad(out,"min interval")
		if(!temp["interval"])temp["interval"]=t[node,"value"]+0
	}
	node=wt_field(t,1,"tracker id")
	if(node){if(t[node,"type"]!="string")return wt_bad(out,"tracker id");temp["trackerid"]=t[node,"value"]}
	offer=wt_field(t,1,"offer");answer=wt_field(t,1,"answer");code=1
	if(offer||answer){
		node=wt_field(t,1,"offer_id")
		if((offer&&answer)||peer==""||t[node,"type"]!="string"||!(id=json_id_decode(t[node,"value"])))return wt_bad(out,"signal identity")
		sdp=wt_sdp(t,offer?offer:answer,offer?"6f66666572":"616e73776572")
		if(!sdp)return wt_bad(out,"signal shape")
		if(answer){if(!(("pending" SUBSEP id) in s))return 0;code=3}
		else{
			if(("seen" SUBSEP peer SUBSEP id) in s)return 0
			if(s["seen-count"]>=32)return wt_bad(out,"offer capacity")
			code=2
		}
		temp["peer"]=peer;temp["offerid"]=id;temp["sdp"]=sdp
	}
	for(k in temp)out[k]=temp[k]
	if("trackerid" in temp)s["trackerid"]=temp["trackerid"]
	if(code==3){delete s["pending",id];s["pending-count"]--}
	if(code==2){s["seen",peer,id]=now+50000;s["seen-count"]++}
	return code
}
