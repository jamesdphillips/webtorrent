# Only authenticated, decoded responses enter here. Unknown wire IDs do not allocate state.
# 1 success, -1 terminal check failure, 487 recovered role conflict, 0 ignored.
function ice_deliver(s,p,q,t,transaction,source,destination,reply,now,newtie,connection,k,    key,token,id,code,mapped,valid,list,component,scope) {
	if(length(transaction)!=24||transaction!~/^[A-Fa-f0-9]+$/||!("code" in reply))return 0
	key="wire" SUBSEP s["generation"] SUBSEP tolower(transaction)
	if(!(key in t))return 0
	token=t[key];id=t[token,"pair"]
	if(t[token,"generation"]!=s["generation"]||now<s["clock"]||now>9007199254740991||now!=int(now))return 0
	if(now>=t[token,"expires"]&&(t[token,"canceled"]||t[token,"count"]>=t[token,"rc"])){ice_tx_fail(s,p,t,token);ice_tx_drop(t,token);ice_status(s,p);return 0}
	if(t[token,"tcp"]!=""){
		connection=ice_tcp_id(connection)
		if("x"connection!="x"t[token,"connection"]||!ice_tcp_bound(k,connection,t[token,"tcp"],p[id,"base"],destination,source))return 0
	}else if(connection!="")return 0
	code=reply["code"]
	if(code!=0&&(code<300||code>699||code!=int(code)))return 0
	if("x"source!="x"t[token,"destination"]||"x"destination!="x"t[token,"source"]){
		ice_tx_fail(s,p,t,token,1);ice_tx_drop(t,token);ice_status(s,p);return-1
	}
	if(code==487){
		if(!ice_tie_valid(newtie)||"x"tolower(newtie)=="x"s["tie"])return 0
		ice_change_role(s,p,t[token,"role"]=="controlling"?"controlled":"controlling")
		s["tie"]=tolower(newtie);s["clock"]=now
		if(p[id,"state"]!="Removed")ice_trigger(s,p,q,t,id,0)
		ice_tx_drop(t,token);ice_status(s,p)
		return 487
	}
	s["clock"]=now
	if(code){ice_tx_fail(s,p,t,token,1);ice_tx_drop(t,token);ice_status(s,p);return-1}
	scope=0
	if(reply["family"]==6&&tolower(substr(reply["address"],1,3))~/^fe[89ab]$/)scope=t[token,"source-scope"]
	mapped=ice_endpoint(reply["family"],reply["address"],reply["port"],scope)
	if(mapped=="")return 0
	valid=ice_valid(s,p,t,token,mapped)
	if(valid=="")return 0
	if(t[token,"tcp"]!=""){k[connection,"generation"]=s["generation"];k[connection,"confirmed"]=now}
	if((t[token,"role"]=="controlling"&&t[token,"nominate"]!="")||(t[token,"role"]=="controlled"&&t[token,"remote-nominate"]))ice_select(s,p,q,t,valid)
	ice_tx_drop(t,token);ice_status(s,p)
	return 1
}
