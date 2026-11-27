# Callers authenticate old-* with previous credentials; all other input uses new keys.
$1=="restart" {
	if(NF!=5||(restart_pending&&s["state"]!="Failed")||!s["generation"]||!ice_credentials_valid($3,$4)||!ice_credentials_valid($5,$4)||"x"$5=="x"remote_ufrag||(cs["state"]=="active"&&$2<cs["clock"])){answer("INVALID");next}
	keep_previous=previous["live"]&&cs["generation"]==previous["generation"]
	old_ufrag=s["ufrag"];old_remote=remote_ufrag;old_role=s["role"];old_tie=s["tie"];old_generation=s["generation"]
	id=s["selected",1,1];old_priority=110*16777216+p[id,"local-priority"]%16777216
	if(!ice_restart(s,p,q,t,$3,$4,$2,50,"")){answer("INVALID");next}
	if(!keep_previous){
		previous["ufrag"]=old_ufrag;previous["remote"]=old_remote
		previous["role"]=old_role;previous["tie"]=old_tie;previous["generation"]=old_generation
		previous["priority"]=old_priority;previous["clock"]=$2
		previous["live"]=(cs["generation"]==old_generation&&cs["state"]=="active")
	}
	for(key in c)delete c[key]
	for(key in owned)delete owned[key]
	for(key in accepted)delete accepted[key]
	for(key in confirmed)delete confirmed[key]
	triggered=0;conflicts=0;policy_role="";policy_tie=""
	remote_ufrag=$5;restart_pending=1
	answer("RESTARTED " s["generation"] " " s["role"]);next
}
$1=="restart-commit" {
	id=s["selected",1,1]
	if(NF!=2||!restart_pending||!id||s["state"]!="Completed"||$2<s["clock"]||(previous["live"]&&cs["generation"]!=s["generation"])){answer("INVALID");next}
	previous["live"]=0;restart_pending=0;answer("COMMITTED " s["generation"]);next
}
$1=="generation" {answer("GENERATION " s["generation"] " " restart_pending+0 " " previous["live"]+0);next}
$1=="old-receive" {
	if(NF!=6||!previous["live"]||cs["generation"]!=previous["generation"]||!agent_packet($5)){answer("IGNORE");next}
	transaction=bytes_hex(packet,9,12)
	if(!ice_response_fields(packet,n,attributes,reply,transaction)){answer("IGNORE");next}
	result=ice_consent_reply(cs,ct,$2,transaction,$3,$4,reply["code"])
	answer(consent_report() " " result);next
}
$1=="old-request" {
	if(NF!=6||!previous["live"]||!ice_consent_time($2)||$2<previous["clock"]||"x"$3!="x"cs["peer"]||"x"$4!="x"cs["base"]||!agent_packet($5)){answer("IGNORE");next}
	code=ice_request_fields(packet,n,attributes,request,previous["ufrag"],previous["remote"])
	if(code){answer("IGNORE");next}
	if(request["role"]==previous["role"]){answer("IGNORE");next}
	previous["clock"]=$2
	split($3,ep,":")
	count=ice_stun_response(response,packet,n,0,ep[2],ep[3],unknown)
	if(!count){answer("IGNORE");next}
	answer("REPLY 0 " bytes_hex(response,1,count));next
}
