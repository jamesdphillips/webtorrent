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
$1=="init"||$1=="init-local"{
	if(s["generation"])exit 1
	local_only=($1=="init-local");remote_ufrag=(local_only?"":$7)
	if(NF!=(local_only?6:7)||!ice_reset(s,p,q,t,$3,$4,$2,50)||!ice_credentials(s,$5,$6)||(!local_only&&!ice_credentials_valid($7,$6)))exit 1
	if(local_only&&!agent_stage_open($5,$6))exit 1
	answer("READY");next
}
$1=="local"||$1=="remote"{
	if(s["prepared"]||(NF!=8&&NF!=9)){answer("INVALID");next}
	id=ice_candidate(c,$1,$2,$3,$4,$5,$6,$7,$8,$9)
	if(id&&$1=="local"){
		key=ice_net_key($4,$9)
		if((key in owned)&&(owned[key,"list"]!=$2||owned[key,"component"]!=$3))exit 1
		owned[key]=1;owned[key,"list"]=$2;owned[key,"component"]=$3
		if(local_only&&!agent_stage_own($2,$3,$4,$9))exit 1
	}
	answer(id?"CANDIDATE " id:"INVALID");next
}
$1=="start"||$1=="await"{
 if(local_only&&!agent_stage_adopt()){answer("INVALID");next}
 formed=($1=="start"?ice_form(s,p,q,c,$2):ice_await(s,p,q,c,$2))
 if(formed&&adopting)agent_resume()
 answer(formed?($1=="start"?"FORMED " p["n"]:"WAITING"):"INVALID");next
}
$1=="send"{
	token=ice_next(s,p,q,t,$2)
	if(token==""){answer("WAIT");next}
	id=t[token,"pair"];priority=110*16777216+p[id,"local-priority"]%16777216
	n=ice_stun_request(packet,$3,remote_ufrag ":" s["ufrag"],t[token,"role"],s["tie"],priority,t[token,"nominate"]!="")
	if(!n)exit 1
	t[token,"offer-priority"]=priority
	answer("SEND " token " " bytes_hex(packet,1,n));next
}
$1=="bind"{
	if((NF!=4&&NF!=5)||!(($3 SUBSEP "generation") in t)){answer("DROP");next}
	id=t[$3,"pair"];connection="";base=p[id,"base"]
	if(p[id,"tcp"]!=""){
		connection=ice_tcp_id($5)
		if(!((connection SUBSEP "tcp") in k)){answer("DROP");next}
		base=k[connection,"source"]
	}else if(NF!=4){answer("DROP");next}
	split(base,ep,":")
	answer(ice_bind(s,p,t,$3,$4,base,p[id,"remote"],t[$3,"offer-priority"],$2,ep[4],connection,k)?"BOUND":"DROP");next
}
$1=="destination"{
	if(!(($2 SUBSEP "generation") in t)){answer("INVALID");next}
	id=t[$2,"pair"]
	if(p[id,"tcp"]!=""){
		connection=(t[$2,"connection"]!=""?t[$2,"connection"]:p[id,"connection"])
		answer("TCP-TARGET " p[id,"base"] " " p[id,"remote"] " " p[id,"tcp"] " " (connection!=""?connection:"-"));next
	}
	answer("TARGET " p[id,"base"] " " p[id,"remote"]);next
}
$1=="tick"{token=ice_tick(s,p,t,$2);answer(token!=""?"RETRY " token:"WAIT");next}
$1=="selected"{
	id=s["selected",$2,$3]
	if(id!=""&&p[id,"tcp"]!=""){
		answer("TCP-PATH " p[id,"connection"] " " p[id,"base"] " " p[id,"remote"] " " p[id,"tcp"]);next
	}
	answer(id!=""?"PATH " p[id,"base"] " " p[id,"remote"]:"PENDING");next
}
$1=="description"{
 id=s["selected",$2,$3];candidate=p[id,"candidate"]
 if(NF!=3||!id){answer("PENDING");next}
 answer("DESCRIPTION " p[id,"local"] " " p[id,"local-priority"] " " s["local",candidate,"type"] " " (p[id,"tcp"]!=""?p[id,"tcp"]:"-") " " s["role"] " " p[id,"remote"]);next
}
$1=="status"{ice_status(s,p);answer("STATUS " s["state"] " " s["role"] " " triggered+0 " " conflicts+0);next}
$1=="learned"{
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
