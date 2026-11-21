function ws_uint(n,max){return n>=0&&n<=max&&n==int(n)}
function ws_init(s,m,client,limit,    key){
	if((client!=0&&client!=1)||!ws_uint(limit,1048576)||!limit)return 0
	for(key in s)delete s[key]
	for(key in m)delete m[key]
	s["ready"]=1;s["client"]=client;s["limit"]=limit;s["phase"]="first"
	return 1
}
function ws_bad(s,m,code,    key){
	s["failed"]=code;s["phase"]="failed";s["message-size"]=s["message-op"]=0
	for(key in m)delete m[key]
	for(key in s)if(index(key,"control" SUBSEP)==1)delete s[key]
	return -1
}
function ws_status(code){return ws_uint(code,4999)&&((code>=1000&&code<=1014&&code!=1004&&code!=1005&&code!=1006)||code>=3000)}
function ws_header(s,m,out){
	if(s["opcode"]<8&&s["message-size"]+s["length"]>s["limit"])return ws_bad(s,m,1009)
	s["position"]=s["mask-position"]=0
	s["phase"]=(s["masked"]?"mask":"payload")
	if(!s["masked"]&&!s["length"])return ws_finish(s,m,out)
	return 0
}
function ws_eof(s,m){if(s["failed"])return -1;return s["got-close"]&&s["sent-close"]?1:ws_bad(s,m,1006)}
