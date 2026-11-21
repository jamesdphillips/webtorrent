# Host is the URL authority; path includes any query, but no fragment.
function wsh_request(host,path,key,    i,p,port){
	if(length(host)>255||host!~/^([A-Za-z0-9.-]+|\[[0-9A-Fa-f:.]+\])(:[0-9]+)?$/)return ""
	p=host;sub(/^\[[^]]+\]/,"",p)
	if(index(p,":")){
		sub(/^.*:/,"",p);port=p+0
		if(port<1||port>65535)return ""
	}
	if(length(path)>4096||substr(path,1,1)!="/"||path~/[^A-Za-z0-9._~!$&'()*+,;=:@%\/?-]/)return ""
	for(i=1;i<=length(path);i++)if(substr(path,i,1)=="%"){
		if(substr(path,i+1,2)!~/^[0-9A-Fa-f][0-9A-Fa-f]$/)return ""
		i+=2
	}
	if(length(key)!=24||substr(key,23)!="=="||substr(key,1,22)~/[^A-Za-z0-9+\/]/||index("AQgw",substr(key,22,1))==0)return ""
	return "GET "path" HTTP/1.1\r\nHost: "host"\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: "key"\r\nSec-WebSocket-Version: 13\r\n\r\n"
}
