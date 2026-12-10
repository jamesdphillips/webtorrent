function consent_report(){return (cs["connection"]!=""?"TCP-CONSENT":"CONSENT") " " (cs["state"]==""?"new":cs["state"]) " " sprintf("%.0f",cs["expires"]+0) " " cs["base"] " " cs["peer"] " " sprintf("%.0f",cs["due"]+0) (cs["connection"]!=""?" "cs["connection"]:"")}
function consent_key(generation,base,peer,connection){return generation SUBSEP base SUBSEP peer (connection!=""?SUBSEP "tcp" SUBSEP connection:"")}
function consent_current(now,    id){
	if(!ice_consent_ready(cs,ct,now,k))return 0
	if(previous["live"]&&cs["generation"]==previous["generation"])return 1
	id=s["selected",1,1]
	if(p[id,"base"]!=cs["base"]||p[id,"remote"]!=cs["peer"]||s["generation"]!=cs["generation"]||"x"p[id,"connection"]!="x"cs["connection"]){ice_consent_end(cs,ct,"changed");return 0}
	return 1
}
function consent_confirm(base,peer,now,connection,    key){
	key=consent_key(s["generation"],base,peer,connection);confirmed[key]=now
	if(cs["base"]==base&&cs["peer"]==peer&&cs["generation"]==s["generation"]&&"x"cs["connection"]=="x"connection&&consent_current(now))cs["expires"]=now+30000
}
$1=="consent-start"{
	if(NF!=3){answer("INVALID");next}
	id=s["selected",1,1];key=consent_key(s["generation"],p[id,"base"],p[id,"remote"],p[id,"connection"])
	if(!id||!(key in confirmed)){answer("PENDING");next}
	if(cs["generation"]!=s["generation"]||cs["base"]!=p[id,"base"]||cs["peer"]!=p[id,"remote"]||"x"cs["connection"]!="x"p[id,"connection"]||cs["state"]!="active"){
		if(!ice_consent_begin(cs,ct,p[id,"base"],p[id,"remote"],confirmed[key],$2,$3,s["generation"],p[id,"connection"],k)){answer("INVALID");next}
	}
	if(restart_pending&&cs["generation"]==s["generation"]&&cs["state"]=="active"){
		array_clear(association_paths)
		previous["live"]=0;restart_pending=0
	}
	consent_current($2);answer(consent_report());next
}
$1=="consent-state"{
	if(NF!=2){answer("INVALID");next}
	consent_current($2);answer(consent_report());next
}
$1=="consent-send"{
	if(NF!=4){answer("INVALID");next}
	if(!consent_current($2)){answer(consent_report());next}
	if(("wire" SUBSEP s["generation"] SUBSEP $3) in t){answer("WAIT");next}
	if(!ice_consent_send(cs,ct,$2,$3,$4,k)){answer("WAIT");next}
	id=s["selected",1,1];priority=110*16777216+p[id,"local-priority"]%16777216
	name=remote_ufrag ":" s["ufrag"];role=s["role"];tie=s["tie"]
	if(previous["live"]&&cs["generation"]==previous["generation"]){
		name=previous["remote"] ":" previous["ufrag"];role=previous["role"];tie=previous["tie"];priority=previous["priority"]
	}
	n=ice_stun_request(packet,$3,name,role,tie,priority,0)
	if(!n)exit 1
	answer((cs["connection"]!=""?"TCP-CONSENT":"CONSENT") " SEND " bytes_hex(packet,1,n) (cs["connection"]!=""?" "cs["connection"]:""));next
}
function agent_consent_bound(source,base,connection,    id,key,pair_connection){
 if(connection!=""){
  if(!((connection SUBSEP "source") in k)||!((connection SUBSEP "peer") in k))return 0
  base=k[connection,"source"]
  if(!ice_tcp_socket(k,connection,base,source))return 0
 }
 key="selected" SUBSEP 1 SUBSEP 1;if(!(key in s))return 0
 id=s[key];key=id SUBSEP "connection";pair_connection=(key in p?p[key]:"")
 return id&&!((id SUBSEP "invalid") in p&&p[id,"invalid"])&&p[id,"base"]==base&&p[id,"remote"]==source&&"x"pair_connection=="x"connection
}
