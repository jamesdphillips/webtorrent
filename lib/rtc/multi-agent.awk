function answer(text,    i,valid){
	if(audit!=""&&$1=="selected"){
		print "selected",s["clock"],s["role"],text>>audit
		for(i=1;i<=p["n"];i++){
			valid=p[i,"valid"]
			print "pair",i,p[i,"base"],p[i,"remote"],p[i,"state"],valid,p[i,"remote-nominate"]+0,p[valid,"nominated"]+0,p[i,"hi"],p[i,"lo"]>>audit
		}
		close(audit)
	}
	print text>output;close(output);print "ready">ready;close(ready)
}
$1=="init" {
	if(s["generation"])exit 1
	remote_ufrag=$7
	if(NF!=7||!ice_reset(s,p,q,t,$3,$4,$2,50)||!ice_credentials(s,$5,$6)||!ice_credentials_valid($7,$6))exit 1
	answer("READY");next
}
$1=="local"||$1=="remote" {
	if(s["prepared"]||NF!=8){answer("INVALID");next}
	id=ice_candidate(c,$1,$2,$3,$4,$5,$6,$7,$8)
	if(id&&$1=="local"){
		if(($4 in owned)&&(owned[$4,"list"]!=$2||owned[$4,"component"]!=$3))exit 1
		owned[$4]=1;owned[$4,"list"]=$2;owned[$4,"component"]=$3
	}
	answer(id?"CANDIDATE " id:"INVALID");next
}
$1=="start" {answer(ice_form(s,p,q,c,$2)?"FORMED " p["n"]:"INVALID");next}
$1=="await" {answer(ice_await(s,p,q,c,$2)?"WAITING":"INVALID");next}
$1=="send" {
	token=ice_next(s,p,q,t,$2)
	if(token==""){answer("WAIT");next}
	id=t[token,"pair"];priority=110*16777216+p[id,"local-priority"]%16777216
	n=ice_stun_request(packet,$3,remote_ufrag ":" s["ufrag"],t[token,"role"],s["tie"],priority,t[token,"nominate"]!="")
	if(!n)exit 1
	t[token,"offer-priority"]=priority
	answer("SEND " token " " bytes_hex(packet,1,n));next
}
$1=="bind" {
	id=t[$3,"pair"];split(p[id,"base"],ep,":")
	answer(ice_bind(s,p,t,$3,$4,p[id,"base"],p[id,"remote"],t[$3,"offer-priority"],$2,ep[4])?"BOUND":"DROP");next
}
$1=="destination" {
	if(!(($2 SUBSEP "generation") in t)){answer("INVALID");next}
	answer("TARGET " p[t[$2,"pair"],"base"] " " p[t[$2,"pair"],"remote"]);next
}
$1=="tick" {token=ice_tick(s,p,t,$2);answer(token!=""?"RETRY " token:"WAIT");next}
$1=="receive" {
	if(!agent_packet($5)){answer("INVALID");next}
	transaction=bytes_hex(packet,9,12)
	if(!ice_response_fields(packet,n,attributes,reply,transaction)){answer("INVALID");next}
	if(cs["generation"]==s["generation"]&&("t" transaction) in ct){
		result=ice_consent_reply(cs,ct,$2,transaction,$3,$4,reply["code"])
		answer(consent_report() " " result);next
	}
	wire_key="wire" SUBSEP s["generation"] SUBSEP transaction
	check_token=(wire_key in t?t[wire_key]:"");check_id=(check_token!=""?t[check_token,"pair"]:"")
	if(audit!=""){
		print "response",$2,$4,$3,(check_token!=""?t[check_token,"remote-nominate"]+0:0),reply["code"]>>audit;close(audit)
	}
	result=ice_deliver(s,p,q,t,transaction,$3,$4,reply,$2,$6)
	if(audit!=""){
		print "match",transaction,check_token,"clock",s["clock"],$2,"result",result,reply["family"],reply["address"],reply["port"]>>audit;close(audit)
	}
	if(result==1){
		valid=p[check_id,"valid"];consent_confirm(p[valid,"base"],p[valid,"remote"],$2)
		if(cs["state"]=="active"&&cs["generation"]==s["generation"]){answer(consent_report());next}
	}
	if(result==1&&s["role"]=="controlling")multi_nominate()
	answer("STATE " s["state"] " " result);next
}
$1=="selected" {
	id=s["selected",$2,$3]
	answer(id!=""?"PATH " p[id,"base"] " " p[id,"remote"]:"PENDING");next
}
$1=="status" {ice_status(s,p);answer("STATUS " s["state"] " " s["role"] " " triggered+0 " " conflicts+0);next}
$1=="learned" {
	learned=0;for(i=1;i<=s["remote-count"];i++)if(s["remote",i,"type"]=="prflx")learned++
	answer("LEARNED " learned+0);next
}
{exit 1}
function multi_nominate(    i,id,key,best,list,component){
	for(i=1;i<=p["valid-n"];i++){
		id=p["valid-list",i];list=p[id,"list"];component=p[id,"component"];key=list SUBSEP component
		if(p[id,"invalid"]||s["selected",list,component]!=""||s["nominating",list,component]!="")continue
		if(ice_better(p,id,best[key]))best[key]=id
	}
	for(key in best)if(!ice_nominate(s,p,q,t,best[key]))exit 1
}
