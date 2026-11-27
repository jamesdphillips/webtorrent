# Canonical endpoints enter only after packet authentication and credential checks.
function ice_remote(s,list,component,address,priority,foundation,type,tcp,    key,id) {
	if(!ice_tcp_type(tcp)||list<1||list>256||list!=int(list)||component<1||component>256||component!=int(component)||!ice_endpoint_valid(address))return 0
	if(priority<1||priority>2147483647||priority!=int(priority)||foundation!~/^[A-Za-z0-9+\/:_-]+$/||length(foundation)>32||type!~/^(host|srflx|prflx|relay)$/)return 0
	list+=0;component+=0
	key=ice_net_key(list SUBSEP component SUBSEP address,tcp)
	id=s["remote-key",key]
	if(id)return id
	if(s["remote-count"]>=256)return 0
	id=++s["remote-count"];s["remote-key",key]=id
	s["remote",id,"address"]=address;s["remote",id,"priority"]=priority
	s["remote",id,"foundation"]=foundation;s["remote",id,"type"]=type;s["remote",id,"tcp"]=tcp
	return id
}
function ice_endpoint_valid(address,    parts) {
	return split(address,parts,":")==4&&"x"address=="x"ice_endpoint(parts[1],parts[2],parts[3],parts[4])
}
function ice_learn_check(s,p,list,component,base,source,priority,tcp,    local_parts,remote_parts,id,candidate,remote,key) {
	if(!ice_tcp_type(tcp)||list<1||list>256||list!=int(list)||component<1||component>256||component!=int(component)||priority<1||priority>2147483647||priority!=int(priority))return 0
	if(!ice_endpoint_valid(base)||!ice_endpoint_valid(source))return 0
	split(base,local_parts,":");split(source,remote_parts,":")
	if(local_parts[1]!=remote_parts[1])return 0
	key=ice_net_key(list SUBSEP component SUBSEP base SUBSEP source,tcp)
	id=p["key",key]
	if(id)return p[id,"state"]=="Discarded"?0:id
	if(s["selected",list,component]!=""||p["n"]>=4096||s["checks"]>=(s["pair-limit"]?s["pair-limit"]:100))return 0
	candidate=ice_local_match(s,base,list,component,tcp)
	if(!candidate||"x"s["local",candidate,"base"]!="x"base)return 0
	remote=ice_remote(s,list,component,source,priority,ice_remote_foundation(s),"prflx",ice_tcp_opposite(tcp))
	if(!remote)return 0
	id=ice_pair(s,p,list,component,base,source,s["local",candidate,"foundation"] ":" s["remote",remote,"foundation"],s["local",candidate,"priority"],s["remote",remote,"priority"],tcp)
	if(!id)return 0
	s["checks"]++
	return id
}
function ice_remote_foundation(s,    foundation,i,collision) {
	do{
		foundation="peer"++s["remote-foundation"];collision=0
		for(i=1;i<=s["remote-count"];i++)if("x"foundation=="x"s["remote",i,"foundation"]){collision=1;break}
	}while(collision)
	return foundation
}
