function peer_read(name,    path,line,n){
	path=ENVIRON["WS_WORK"]"/"name;n=(getline line < path);close(path)
	return n==1?line:"!"
}
function peer_unhex(hex,b,    key,at){
	for(key in b)delete b[key]
	if(length(hex)%2||hex~/[^0-9a-f]/)return -1
	for(at=1;at<=length(hex);at+=2)b[(at+1)/2]=json_hex_byte(hex,at)
	return length(hex)/2
}
BEGIN{
	if(!ws_init(s,m,1,65536)||!wt_init(tr,ENVIRON["WT_HASH"],ENVIRON["WT_PEER"]))exit 1
	token=peer_read("tracker-id");if(token!="!")tr["trackerid"]=token
	kind=ENVIRON["WT_EVENT"];slot=ENVIRON["WT_SLOT"];opcode=1
	if(kind=="close"){opcode=8;p[1]=3;p[2]=232;size=2}
	else if(kind=="close-reply"){
		opcode=8;size=peer_unhex(peer_read("close-body"),p);if(size<0||size>125)exit 1
	}else if(kind=="pong"){
		if(slot!~/^[1-4]$/)exit 1
		opcode=10;size=peer_unhex(peer_read("ping"slot),p);if(size<0||size>125)exit 1
	}else{
		if(kind=="answer"){
			if(slot!~/^[1-4]$/||!wt_uint(ENVIRON["WT_NOW"],9007199254690991))exit 1
			received=peer_read("signal"slot".ready");now=ENVIRON["WT_NOW"]+0
			if(!wt_uint(received,9007199254690991)||now<received+0||now-received>=50000)exit 1
			n=peer_unhex(peer_read("signal"slot".json"),raw)
			if(n<0||!json_parse(j,raw,n,tree)||wt_message(tr,tree,received,value)!=2)exit 1
			text=wt_answer(tr,value["peer"],value["offerid"],peer_read("signal"slot".answer"))
		}else if(kind=="offer"){
			if(slot!~/^[1-4]$/||!wt_uint(ENVIRON["WT_NOW"],9007199254690991))exit 1
			now=ENVIRON["WT_NOW"]+0
			if(split(peer_read("outgoing"slot".pending"),pending," ")!=2)exit 1
			if(!wt_uint(pending[2],9007199254690991)||now<pending[2]+0||now-pending[2]>=50000)exit 1
			if(pending[1]~/[^0-9a-f]/||!wt_pending(tr,pending[1],pending[2]))exit 1
			offers[1,"id"]=pending[1];offers[1,"sdp"]=peer_read("outgoing"slot".offer")
			text=wt_announce(tr,"",ENVIRON["WT_LEFT"],ENVIRON["WT_DOWN"],ENVIRON["WT_UP"],offers,1)
		}else text=wt_announce(tr,kind,ENVIRON["WT_LEFT"],ENVIRON["WT_DOWN"],ENVIRON["WT_UP"],offers,0)
		if(text=="")exit 1
		size=length(text)
		for(i=1;i<256;i++)ord[sprintf("%c",i)]=i
		for(i=1;i<=size;i++)p[i]=ord[substr(text,i,1)]
	}
	valid=1
}
{for(i=1;i<=NF;i++)mask[++count]=$i}
END{
	if(!valid||count!=4||!(n=ws_send(s,opcode,p,size,mask,wire)))exit 1
	for(i=1;i<=n;i++)printf "%c",wire[i]
}
