# Bind a wire request after transport ownership and endpoints are known.
function ice_bind(s,p,t,token,transaction,source,destination,priority,now,scope,connection,k,    key,lifetime,id) {
	if(t[token,"generation"]!=s["generation"]||t[token,"transaction"]!=""||length(transaction)!=24||transaction!~/^[A-Fa-f0-9]+$/)return 0
	id=t[token,"pair"]
	if(t[token,"tcp"]!=""){
		connection=ice_tcp_id(connection)
		if(!ice_tcp_bound(k,connection,t[token,"tcp"],p[id,"base"],source,destination))return 0
	}else if(connection!=""||"x"source!="x"p[id,"base"]||"x"destination!="x"p[id,"remote"]||source!~/^[!-~]+$/||destination!~/^[!-~]+$/)return 0
	if(priority<1||priority>2147483647||priority!=int(priority)||now<s["clock"]||now>9007199254740991||now!=int(now))return 0
	if(scope<0||scope>4294967295||scope!=int(scope))return 0
	transaction=tolower(transaction);key=s["generation"] SUBSEP transaction
	if(t["wire",key]!="")return 0
	lifetime=t[token,"expires"]-t[token,"sent"]
	if(now+lifetime>9007199254740991)return 0
	t[token,"due"]+=now-t[token,"sent"];t[token,"sent"]=now;t[token,"expires"]=now+lifetime
	t[token,"transaction"]=transaction;t[token,"source"]=source;t[token,"destination"]=destination;t[token,"priority"]=priority
	t[token,"source-scope"]=scope+0;t[token,"connection"]=connection
	t["wire",key]=token;s["clock"]=now
	if(t[token,"tcp"]!="")p[id,"connection"]=connection
	return 1
}
