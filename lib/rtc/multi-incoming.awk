$1=="request"{agent_incoming($2,$3,$4,$5,"","");next}
function agent_incoming(now,source,base,hex,tcp,connection,    owned_key,code,role_result,id,key,i,count,ep) {
	owned_key=ice_net_key(base,tcp)
	if(now<s["clock"]||!(owned_key in owned)||!ice_endpoint_valid(source)){answer("IGNORE");return}
	if(!agent_packet(hex)){answer("IGNORE");return}
	code=ice_request_fields(packet,n,attributes,request,s["ufrag"],remote_ufrag)
	if(audit!=""){print "request",now,base,source,request["nominate"]+0,code>>audit;close(audit)}
	if(!code){
		role_result=ice_role_request(s,p,request["role"],request["tie"])
		if(role_result<0){answer("IGNORE");return}
		if(role_result==487){code=487;conflicts++}
		else{
			s["clock"]=now
			id=ice_learn_check(s,p,owned[owned_key,"list"],owned[owned_key,"component"],base,source,request["priority"],tcp)
			if(!id){if(request["nominate"])code=400;else{answer("IGNORE");return}}
			if(!code&&tcp!=""){
				if(p[id,"connection"]!=""&&p[id,"connection"]!=connection){answer("IGNORE");return}
				p[id,"connection"]=connection
			}
			if(!code&&request["nominate"]&&nomination_policy=="single"){
				if(policy_role!=s["role"]||policy_tie!=s["tie"]){
					for(key in accepted)delete accepted[key]
					policy_role=s["role"];policy_tie=s["tie"]
				}
				key=s["generation"] SUBSEP p[id,"list"] SUBSEP p[id,"component"]
				if((key in accepted)&&accepted[key]!=id)code=400
			}
			if(!code){
				if(!ice_trigger(s,p,q,t,id,request["nominate"])){if(request["nominate"])code=400;else{answer("IGNORE");return}}
				else{
					triggered++
					if(request["nominate"]&&nomination_policy=="single")accepted[key]=id
				}
			}
		}
	}
	unknown["n"]=request["unknown-count"]
	for(i=1;i<=unknown["n"];i++)unknown[i]=request["unknown",i]
	split(source,ep,":")
	count=ice_stun_response(response,packet,n,code,ep[2],ep[3],unknown)
	if(!count){answer("IGNORE");return}
	answer("REPLY " code " " bytes_hex(response,1,count));return
}
function agent_packet(hex,    i,key){
	for(key in packet)delete packet[key]
	n=length(hex)/2
	if(n<20||n>65552||n!=int(n)||hex!~/^[0-9a-f]+$/)return 0
	for(i=1;i<=n;i++)packet[i]=hex_byte(hex,i*2-1)
	return 1
}
