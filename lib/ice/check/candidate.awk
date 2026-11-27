# Candidate metadata before checklist construction; endpoints are canonical local IDs.
function ice_candidate(c,side,list,component,address,base,priority,foundation,type,tcp,    key,id,parts) {
	if(!ice_tcp_type(tcp)||side!~/^(local|remote)$/||list<1||list>256||list!=int(list)||component<1||component>256||component!=int(component))return 0
	if(!ice_endpoint_valid(address)||!ice_endpoint_valid(base)||priority<1||priority>2147483647||priority!=int(priority))return 0
	if(foundation!~/^[A-Za-z0-9+\/]+$/||length(foundation)>32||type!~/^(host|srflx|prflx|relay)$/)return 0
	list+=0;component+=0
	if(side=="remote")base=address
	if(type=="host"&&"x"address!="x"base)return 0
	if(tcp=="active"){split(address,parts,":");if(parts[3]!=9)return 0}
	key=ice_net_key(side SUBSEP list SUBSEP component SUBSEP address SUBSEP base,tcp);id=c["key",key]
	if(!id){
		if(c[side,"n"]>=256)return 0
		id=++c[side,"n"];c["key",key]=id
		c[side,id,"list"]=list;c[side,id,"component"]=component
		c[side,id,"address"]=address;c[side,id,"base"]=base;c[side,id,"tcp"]=tcp
	}else if(c[side,id,"priority"]>=priority)return id
	c[side,id,"priority"]=priority;c[side,id,"foundation"]=foundation;c[side,id,"type"]=type
	return id
}
function ice_form(s,p,q,c,limit,    local_id,remote_id,a,b,base,remote,list,component,key,id,n,v,lp,rp,lmax,rmax,paired,count,lt,rt) {
	if(s["role"]!~/^(controlling|controlled)$/||s["prepared"]||p["n"]||s["local-count"]||s["remote-count"]||limit<1||limit>4096||limit!=int(limit))return 0
	for(local_id=1;local_id<=c["local","n"];local_id++){list=c["local",local_id,"list"];if(c["local",local_id,"component"]>lmax[list])lmax[list]=c["local",local_id,"component"]}
	for(remote_id=1;remote_id<=c["remote","n"];remote_id++){list=c["remote",remote_id,"list"];if(c["remote",remote_id,"component"]>rmax[list])rmax[list]=c["remote",remote_id,"component"]}
	for(local_id=1;local_id<=c["local","n"];local_id++)for(remote_id=1;remote_id<=c["remote","n"];remote_id++){
		list=c["local",local_id,"list"];component=c["local",local_id,"component"]
		if(list!=c["remote",remote_id,"list"]||component!=c["remote",remote_id,"component"])continue
		lt=c["local",local_id,"tcp"];rt=c["remote",remote_id,"tcp"]
		if(!ice_tcp_pair(lt,rt)||lt=="passive")continue
		split(c["local",local_id,"address"],a,":");split(c["remote",remote_id,"address"],b,":")
		if(a[1]!=b[1]||(a[1]==6&&((substr(a[2],1,3)~/^fe[89ab]$/)!=(substr(b[2],1,3)~/^fe[89ab]$/))))continue
		base=c["local",local_id,"base"];remote=c["remote",remote_id,"address"]
		if(b[1]==6&&substr(b[2],1,3)~/^fe[89ab]$/){split(base,a,":");if(!a[4])continue;remote=ice_endpoint(6,b[2],b[3],a[4])}
		paired[list,component]=1
		key=ice_net_key(list SUBSEP component SUBSEP base SUBSEP remote,lt);id=v["key",key]
		if(!id){id=++n;v["key",key]=id;v[id,"list"]=list;v[id,"component"]=component;v[id,"base"]=base;v[id,"remote"]=remote;v[id,"tcp"]=lt}
		lp=c["local",local_id,"priority"];rp=c["remote",remote_id,"priority"]
		ice_priority_set(v,"new",lp,rp,s["role"])
		if(v[id,"local-priority"]&&!ice_better(v,"new",id))continue
		v[id,"local-priority"]=lp;v[id,"remote-priority"]=rp
		v[id,"foundation"]=c["local",local_id,"foundation"] ":" c["remote",remote_id,"foundation"]
		v[id,"hi"]=v["new","hi"];v[id,"lo"]=v["new","lo"]
	}
	for(list in lmax){count=(lmax[list]<rmax[list]?lmax[list]:rmax[list]);for(component=1;component<=count;component++)if(!paired[list,component])return 0}
	v["n"]=n
	return ice_admit(s,p,q,c,v,limit)
}
function ice_priority_set(p,id,lp,rp,role,    g,d) {
	g=(role=="controlling"?lp:rp);d=(role=="controlling"?rp:lp)
	p[id,"hi"]=(g<d?g:d);p[id,"lo"]=2*(g>d?g:d)+(g>d)
}
