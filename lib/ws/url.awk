# Preserve the escaped request target; no URI decoding or shell evaluation.
function ws_url(uri,out,    key,scheme,rest,at,authority,host,tail,port,target){
	for(key in out)delete out[key]
	if(length(uri)>4096||uri~/[[:cntrl:][:space:]\\]/)return 0
	at=index(uri,"://");if(!at)return 0
	scheme=tolower(substr(uri,1,at-1));if(scheme!="ws"&&scheme!="wss")return 0
	rest=substr(uri,at+3);sub(/#.*/,"",rest)
	if(!match(rest,/^[^\/?]*/))return 0
	authority=substr(rest,1,RLENGTH);target=substr(rest,RLENGTH+1)
	if(substr(target,1,1)!="/")target="/"target
	port=(scheme=="wss"?443:80)
	if(substr(authority,1,1)=="["){
		at=index(authority,"]");if(!at)return 0
		host=substr(authority,2,at-2);tail=substr(authority,at+1)
		if(!ws_ipv6(host))return 0
	}else{
		at=index(authority,":")
		host=(at?substr(authority,1,at-1):authority);tail=(at?substr(authority,at):"")
		if(!ws_dns(host))return 0
	}
	if(tail!=""){
		if(tail!~/^:[0-9]+$/)return 0
		port=substr(tail,2)+0;if(port<1||port>65535)return 0
	}
	if(!wsh_request(authority,target,"dGhlIHNhbXBsZSBub25jZQ=="))return 0
	out["scheme"]=scheme;out["host"]=host;out["port"]=port
	out["authority"]=authority;out["target"]=target
	return 1
}
