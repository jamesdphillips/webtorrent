$1=="receive"{agent_receive($2,$3,$4,$5,$6,"");next}
function agent_receive(now,source,base,hex,newtie,connection,    transaction,wire_key,check_token,check_id,result,valid) {
	if(!agent_packet(hex)){answer("INVALID");return}
	transaction=bytes_hex(packet,9,12)
	if(!ice_response_fields(packet,n,attributes,reply,transaction)){answer("INVALID");return}
	if(cs["generation"]==s["generation"]&&"x"cs["connection"]=="x"connection&&("t" transaction) in ct){
		result=ice_consent_reply(cs,ct,now,transaction,source,base,reply["code"],connection,k)
		answer(consent_report() " " result);return
	}
	wire_key="wire" SUBSEP s["generation"] SUBSEP transaction
	check_token=(wire_key in t?t[wire_key]:"");check_id=(check_token!=""?t[check_token,"pair"]:"")
	if(audit!=""){
		print "response",now,base,source,(check_token!=""?t[check_token,"remote-nominate"]+0:0),reply["code"]>>audit;close(audit)
	}
	result=ice_deliver(s,p,q,t,transaction,source,base,reply,now,newtie,connection,k)
	if(audit!=""){
		print "match",transaction,check_token,"clock",s["clock"],now,"result",result,reply["family"],reply["address"],reply["port"]>>audit;close(audit)
	}
	if(result==1){
		valid=p[check_id,"valid"];consent_confirm(p[valid,"base"],p[valid,"remote"],now,p[valid,"connection"])
		if(cs["state"]=="active"&&cs["generation"]==s["generation"]){answer(consent_report());return}
	}
	if(result==1&&s["role"]=="controlling")multi_nominate()
	answer("STATE " s["state"] " " result);return
}
