$1=="request"{agent_incoming($2,$3,$4,$5,"","");next}
function agent_incoming(now,source,base,hex,tcp,connection){
 if(local_only)agent_staged(now,source,base,hex,tcp,connection)
 else agent_request(now,source,base,hex,tcp,connection,s,p,owned,0,remote_ufrag)
}
function agent_request(now,source,base,hex,tcp,connection,state,pairs,ownership,initial,remote_name,    owned_key,code,role_result,minimal,parsed) {
	owned_key=ice_net_key(base,tcp)
	if(now<0||now>9007199254740991||now!=int(now)||now<state["clock"]||!(owned_key in ownership)||!ice_endpoint_valid(source)){answer("IGNORE");return}
	if(!agent_packet(hex)){answer("IGNORE");return}
	code=ice_request_fields(packet,n,attributes,request,state["ufrag"],remote_name)
 if(!initial&&code==400&&agent_consent_bound(source,base,connection)){
  parsed=ice_consent_fields(packet,n,attributes,request,state["ufrag"])
  if(parsed>=0){code=parsed;minimal=1}
 }
	if(audit!=""){print "request",now,base,source,request["nominate"]+0,code>>audit;close(audit)}
	if(!code&&!minimal&&(remote_name==""||"x"request["remote-ufrag"]=="x"remote_name)){
		role_result=ice_role_request(state,pairs,request["role"],request["tie"])
		if(initial&&role_result==1)agent_early_role()
		if(role_result<0){answer("IGNORE");return}
		if(role_result==487){code=487;if("x"state["ufrag"]=="x"s["ufrag"])conflicts++}
		else{
			if(initial)code=agent_defer(now,source,base,tcp,connection)
			else code=agent_admit(now,source,base,tcp,connection)
			if(code<0){answer("IGNORE");return}
		}
	}
	agent_reply(code,source)
}
function agent_reply(code,source,    i,count,ep){
	unknown["n"]=request["unknown-count"]
	for(i=1;i<=unknown["n"];i++)unknown[i]=request["unknown",i]
	split(source,ep,":")
	count=ice_stun_response(response,packet,n,code,ep[2],ep[3],unknown)
	if(!count){answer("IGNORE");return}
	answer("REPLY " code " " bytes_hex(response,1,count));return
}

function agent_packet(hex,    i,key){
	array_clear(packet)
	n=length(hex)/2
	if(n<20||n>65552||n!=int(n)||hex!~/^[0-9a-f]+$/)return 0
	for(i=1;i<=n;i++)packet[i]=hex_byte(hex,i*2-1)
	return 1
}

function agent_admit(now,source,base,tcp,connection,    owned_key,id,key,code){
	owned_key=ice_net_key(base,tcp)
	s["clock"]=now
	id=ice_learn_check(s,p,owned[owned_key,"list"],owned[owned_key,"component"],base,source,request["priority"],tcp)
	if(!id){if(request["nominate"])code=400;else return -1}
	if(!code&&tcp!=""){
		if(p[id,"connection"]!=""&&p[id,"connection"]!=connection)return -1
		p[id,"connection"]=connection
	}
	if(!code&&request["nominate"]&&nomination_policy=="single"){
		if(policy_role!=s["role"]||policy_tie!=s["tie"]){
			array_clear(accepted)
			policy_role=s["role"];policy_tie=s["tie"]
		}
		key=s["generation"] SUBSEP p[id,"list"] SUBSEP p[id,"component"]
		if((key in accepted)&&accepted[key]!=id)code=400
	}
	if(!code){
		if(!ice_trigger(s,p,q,t,id,request["nominate"])){if(request["nominate"])code=400;else return -1}
		else{
			triggered++
			if(request["nominate"]&&nomination_policy=="single")accepted[key]=id
		}
	}
	return code+0
}
