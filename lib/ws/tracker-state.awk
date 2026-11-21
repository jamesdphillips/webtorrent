BEGIN{for(wt_i=1;wt_i<128;wt_i++)WT_ASCII[sprintf("%c",wt_i)]=sprintf("%02x",wt_i)}
function wt_field(t,id,name,    i,key){
	if(t[id,"type"]!="object")return 0
	for(i=1;i<=length(name);i++)key=key WT_ASCII[substr(name,i,1)]
	return t[id,"key",key]
}
function wt_uint(n,max){return n~/^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$/&&n+0>=0&&n+0<=max&&n+0==int(n+0)}
function wt_init(s,hash,peer,    k){
	if(!json_id_quote(hash)||!json_id_quote(peer))return 0
	for(k in s)delete s[k]
	s["hash"]=tolower(hash);s["self"]=tolower(peer);s["ready"]=1
	s["pending-count"]=s["seen-count"]=0
	return 1
}
function wt_expire(s,now,    k,count){
	if(!wt_uint(now,9007199254690991))return -1
	now+=0
	for(k in s){
		if((index(k,"pending" SUBSEP)==1||index(k,"seen" SUBSEP)==1)&&s[k]<=now){
			if(index(k,"pending" SUBSEP)==1)s["pending-count"]--
			else s["seen-count"]--
			delete s[k];count++
		}
	}
	return count
}
function wt_pending(s,id,now){
	if(!s["ready"]||!json_id_quote(id)||!wt_uint(now,9007199254690991))return 0
	now+=0
	wt_expire(s,now);id=tolower(id)
	if(s["pending-count"]>=5||(("pending" SUBSEP id) in s))return 0
	s["pending",id]=now+50000;s["pending-count"]++;return 1
}
function wt_bad(out,why,    k){for(k in out)delete out[k];out["error"]=why;return -1}
function wt_sdp(t,id,kind,    type,value,hex,i){
	type=wt_field(t,id,"type");value=wt_field(t,id,"sdp")
	if(t[type,"type"]!="string"||t[type,"value"]!=kind||t[value,"type"]!="string")return ""
	hex=t[value,"value"]
	if(!length(hex)||length(hex)>131072)return ""
	for(i=1;i<=length(hex);i+=2)if(substr(hex,i,2)=="00")return ""
	return hex
}
