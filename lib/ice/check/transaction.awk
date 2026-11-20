function ice_retry_policy(s,rc,rm) {
	if(rc<1||rc>16||rc!=int(rc)||rm<1||rm>64||rm!=int(rm))return 0
	s["rc"]=rc;s["rm"]=rm
	return 1
}
function ice_transaction_limit(s,limit) {
	if(limit<1||limit>4096||limit!=int(limit))return 0
	s["tx-limit"]=limit
	return 1
}
function ice_tx_new(s,p,t,id,now,rto,    token,rc,rm,lifetime,head) {
	rc=(s["rc"]?s["rc"]:7);rm=(s["rm"]?s["rm"]:16)
	lifetime=(2^(rc-1)-1+rm)*rto
	if(now+lifetime>9007199254740991)return ""
	token=s["generation"] ":" ++s["serial"]
	t[token,"generation"]=s["generation"];t[token,"pair"]=id;t[token,"role"]=s["role"]
	t[token,"sent"]=now;t[token,"rto"]=rto;t[token,"count"]=1;t[token,"rc"]=rc
	t[token,"expires"]=now+lifetime;t[token,"due"]=now+(rc==1?rm*rto:rto)
	t[token,"nominate"]=p[id,"nominate"];t[token,"remote-nominate"]=p[id,"remote-nominate"]
	head=t["head"];t[token,"next"]=head
	if(head!="")t[head,"previous"]=token
	t["head"]=token;t["live"]++
	return token
}
function ice_bind(s,p,t,token,transaction,source,destination,priority,now,scope,    key,lifetime) {
	if(t[token,"generation"]!=s["generation"]||t[token,"transaction"]!=""||length(transaction)!=24||transaction!~/^[A-Fa-f0-9]+$/)return 0
	if("x"source!="x"p[t[token,"pair"],"base"]||"x"destination!="x"p[t[token,"pair"],"remote"]||source!~/^[!-~]+$/||destination!~/^[!-~]+$/)return 0
	if(priority<1||priority>2147483647||priority!=int(priority)||now<s["clock"]||now>9007199254740991||now!=int(now))return 0
	if(scope<0||scope>4294967295||scope!=int(scope))return 0
	transaction=tolower(transaction);key=s["generation"] SUBSEP transaction
	if(t["wire",key]!="")return 0
	lifetime=t[token,"expires"]-t[token,"sent"]
	if(now+lifetime>9007199254740991)return 0
	t[token,"due"]+=now-t[token,"sent"];t[token,"sent"]=now;t[token,"expires"]=now+lifetime
	t[token,"transaction"]=transaction;t[token,"source"]=source;t[token,"destination"]=destination;t[token,"priority"]=priority
	t[token,"source-scope"]=scope+0
	t["wire",key]=token;s["clock"]=now
	return 1
}
function ice_tx_drop(t,token,    previous,following,key,prefix,generation,transaction) {
	if(!((token SUBSEP "generation") in t))return
	generation=t[token,"generation"]
	previous=t[token,"previous"];following=t[token,"next"]
	if(previous!="")t[previous,"next"]=following;else t["head"]=following
	if(following!="")t[following,"previous"]=previous
	transaction=t[token,"transaction"]
	if(transaction!="")delete t["wire",generation SUBSEP transaction]
	prefix=token SUBSEP
	for(key in t)if(substr(key,1,length(prefix))==prefix)delete t[key]
	t["live"]--
}
function ice_tx_fail(s,p,t,token,explicit,    id,valid) {
	id=t[token,"pair"]
	if(p[id,"state"]=="Removed"||(!explicit&&(t[token,"canceled"]||p[id,"current"]!=token)))return
	p[id,"state"]="Failed"
	if(t[token,"nominate"]!=""||t[token,"remote-nominate"]){
		valid=(t[token,"nominate"]!=""?t[token,"nominate"]:p[id,"valid"])
		if(valid!="")p[valid,"invalid"]=1
		s["list-forced",p[id,"list"]]=1
	}
}
# Return a token whose saved request must be resent; expiry never resends canceled checks.
function ice_tick(s,p,t,now,    token,following,best) {
	if(now<s["clock"]||now>9007199254740991||now!=int(now))return ""
	s["clock"]=now
	for(token=t["head"];token!="";token=following){
		following=t[token,"next"]
		if(t[token,"generation"]!=s["generation"]||(now>=t[token,"expires"]&&(t[token,"canceled"]||t[token,"count"]>=t[token,"rc"]||t[token,"transaction"]==""))){
			ice_tx_fail(s,p,t,token);ice_tx_drop(t,token)
		}else if(!t[token,"canceled"]&&t[token,"transaction"]!=""&&t[token,"count"]<t[token,"rc"]&&now>=t[token,"due"]&&
			(best==""||t[token,"due"]<t[best,"due"]))best=token
	}
	ice_status(s,p)
	if(best==""||now<s["pace"])return ""
	if(t[best,"expires"]+now-t[best,"due"]>9007199254740991)return ""
	t[best,"expires"]+=now-t[best,"due"]
	t[best,"count"]++
	if(t[best,"count"]==t[best,"rc"])t[best,"due"]=t[best,"expires"]
	else t[best,"due"]=now+2^(t[best,"count"]-1)*t[best,"rto"]
	s["pace"]=now+5
	return best
}
