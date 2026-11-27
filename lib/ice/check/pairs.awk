# Eligible pairs use normalized base and remote endpoint IDs. No packet is trusted here.
# Keep the priority as two exact 32-bit words; a double loses the deciding low bit.
function ice_priority(s,p,id,    g,d) {
	g=p[id,"local-priority"];d=p[id,"remote-priority"]
	if(s["role"]=="controlled"){g=d;d=p[id,"local-priority"]}
	p[id,"hi"]=(g<d?g:d);p[id,"lo"]=2*(g>d?g:d)+(g>d)
}
function ice_better(p,a,b) {
	if(!b)return 1
	if(p[a,"hi"]!=p[b,"hi"])return p[a,"hi"]>p[b,"hi"]
	if(p[a,"lo"]!=p[b,"lo"])return p[a,"lo"]>p[b,"lo"]
	if(p[a,"component"]!=p[b,"component"])return p[a,"component"]<p[b,"component"]
	return a<b
}
function ice_reprioritize(s,p,    id) {
	for(id=1;id<=p["n"];id++)ice_priority(s,p,id)
	for(id=1;id<=p["valid-n"];id++)ice_priority(s,p,p["valid-list",id])
}
function ice_pair(s,p,list,component,base,remote,foundation,lp,rp,tcp,    key,id,oldhi,oldlo) {
	if(!ice_tcp_type(tcp)||(s["role"]!="controlling"&&s["role"]!="controlled"))return 0
	if(list<1||list>256||list!=int(list)||component<1||component>256||component!=int(component))return 0
	if(base!~/^[!-~]+$/||remote!~/^[!-~]+$/||foundation!~/^[A-Za-z0-9+\/:_-]+$/||length(foundation)>65)return 0
	if(lp<1||lp>2147483647||lp!=int(lp)||rp<1||rp>2147483647||rp!=int(rp))return 0
	list+=0;component+=0
	key=ice_net_key(list SUBSEP component SUBSEP base SUBSEP remote,tcp)
	id=p["key",key]
	if(id){
		oldhi=p[id,"hi"];oldlo=p[id,"lo"]
		if((lp<rp?lp:rp)<oldhi||((lp<rp?lp:rp)==oldhi&&2*(lp>rp?lp:rp)+(s["role"]=="controlling"?lp>rp:rp>lp)<=oldlo))return id
	}else{
		if(p["n"]>=4096)return 0
		id=++p["n"];p["key",key]=id
		p[id,"list"]=list;p[id,"component"]=component
		p[id,"base"]=base;p[id,"remote"]=remote;p[id,"state"]="Frozen";p[id,"tcp"]=tcp
		if(!s["group",list,component]++)s["groups"]++
		if(list>s["lists"])s["lists"]=list
		if(component>s["components",list])s["components",list]=component
	}
	p[id,"foundation"]=foundation;p[id,"local-priority"]=lp;p[id,"remote-priority"]=rp
	ice_priority(s,p,id)
	return id
}
