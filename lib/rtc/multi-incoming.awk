$1=="request" {
	if($2<s["clock"]||!($4 in owned)||!ice_endpoint_valid($3)){answer("IGNORE");next}
	if(!agent_packet($5)){answer("IGNORE");next}
	code=ice_request_fields(packet,n,attributes,request,s["ufrag"],remote_ufrag)
	if(audit!=""){print "request",$2,$4,$3,request["nominate"]+0,code>>audit;close(audit)}
	if(!code){
		role_result=ice_role_request(s,p,request["role"],request["tie"])
		if(role_result<0){answer("IGNORE");next}
		if(role_result==487){code=487;conflicts++}
		else{
			s["clock"]=$2
			id=ice_learn_check(s,p,owned[$4,"list"],owned[$4,"component"],$4,$3,request["priority"])
			if(!id){if(request["nominate"])code=400;else{answer("IGNORE");next}}
			if(!code&&request["nominate"]&&nomination_policy=="single"){
				if(policy_role!=s["role"]||policy_tie!=s["tie"]){
					for(key in accepted)delete accepted[key]
					policy_role=s["role"];policy_tie=s["tie"]
				}
				key=s["generation"] SUBSEP p[id,"list"] SUBSEP p[id,"component"]
				if((key in accepted)&&accepted[key]!=id)code=400
			}
			if(!code){
				if(!ice_trigger(s,p,q,t,id,request["nominate"])){if(request["nominate"])code=400;else{answer("IGNORE");next}}
				else{
					triggered++
					if(request["nominate"]&&nomination_policy=="single")accepted[key]=id
				}
			}
		}
	}
	unknown["n"]=request["unknown-count"]
	for(i=1;i<=unknown["n"];i++)unknown[i]=request["unknown",i]
	split($3,ep,":")
	count=ice_stun_response(response,packet,n,code,ep[2],ep[3],unknown)
	if(!count){answer("IGNORE");next}
	answer("REPLY " code " " ice_hex(response,1,count));next
}
function agent_packet(hex,    i,key){
	for(key in packet)delete packet[key]
	n=length(hex)/2
	if(n<20||n>65552||n!=int(n)||hex!~/^[0-9a-f]+$/)return 0
	for(i=1;i<=n;i++)packet[i]=ice_hex_byte(hex,i*2-1)
	return 1
}
