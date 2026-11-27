function consent_report(){return "CONSENT " (cs["state"]==""?"new":cs["state"]) " " sprintf("%.0f",cs["expires"]+0) " " cs["base"] " " cs["peer"] " " sprintf("%.0f",cs["due"]+0)}
function consent_current(now,    id){
	if(previous["live"]&&cs["generation"]==previous["generation"])return ice_consent_ready(cs,ct,now)
	id=s["selected",1,1]
	if(cs["state"]=="active"&&(p[id,"base"]!=cs["base"]||p[id,"remote"]!=cs["peer"]||s["generation"]!=cs["generation"]))ice_consent_end(cs,ct,"changed")
	return ice_consent_ready(cs,ct,now)
}
function consent_confirm(base,peer,now,    key){
	key=s["generation"] SUBSEP base SUBSEP peer;confirmed[key]=now
	if(cs["base"]==base&&cs["peer"]==peer&&cs["generation"]==s["generation"]&&consent_current(now))cs["expires"]=now+30000
}
$1=="consent-start" {
	if(NF!=3){answer("INVALID");next}
	id=s["selected",1,1];key=s["generation"] SUBSEP p[id,"base"] SUBSEP p[id,"remote"]
	if(!id||!(key in confirmed)){answer("PENDING");next}
	if(cs["generation"]!=s["generation"]){
		if(!ice_consent_begin(cs,ct,p[id,"base"],p[id,"remote"],confirmed[key],$2,$3,s["generation"])){answer("INVALID");next}
	}
	if(restart_pending&&cs["generation"]==s["generation"]&&cs["state"]=="active"){previous["live"]=0;restart_pending=0}
	consent_current($2);answer(consent_report());next
}
$1=="consent-state" {
	if(NF!=2){answer("INVALID");next}
	consent_current($2);answer(consent_report());next
}
$1=="consent-send" {
	if(NF!=4){answer("INVALID");next}
	if(!consent_current($2)){answer(consent_report());next}
	if(("wire" SUBSEP s["generation"] SUBSEP $3) in t){answer("WAIT");next}
	if(!ice_consent_send(cs,ct,$2,$3,$4)){answer("WAIT");next}
	id=s["selected",1,1];priority=110*16777216+p[id,"local-priority"]%16777216
	name=remote_ufrag ":" s["ufrag"];role=s["role"];tie=s["tie"]
	if(previous["live"]&&cs["generation"]==previous["generation"]){
		name=previous["remote"] ":" previous["ufrag"];role=previous["role"];tie=previous["tie"];priority=previous["priority"]
	}
	n=ice_stun_request(packet,$3,name,role,tie,priority,0)
	if(!n)exit 1
	answer("CONSENT SEND " bytes_hex(packet,1,n));next
}
