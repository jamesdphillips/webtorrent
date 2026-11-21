# A controlled transport may learn its first usable remote from an authenticated check.
function ice_await(s,p,q,c,limit,    i){
	if(s["role"]!="controlled"||s["prepared"]||p["n"]||s["local-count"]||s["remote-count"]||!c["local","n"]||limit<1||limit>4096||limit!=int(limit))return 0
	for(i=1;i<=c["local","n"];i++)if(!ice_local(s,c["local",i,"address"],c["local",i,"priority"],c["local",i,"base"],c["local",i,"list"],c["local",i,"component"],c["local",i,"foundation"],c["local",i,"type"]))return 0
	for(i=1;i<=c["remote","n"];i++)if(!ice_remote(s,c["remote",i,"list"],c["remote",i,"component"],c["remote",i,"address"],c["remote",i,"priority"],c["remote",i,"foundation"],c["remote",i,"type"]))return 0
	if(!ice_prepare(s,p,q,limit))return 0
	ice_status(s,p);return s["state"]=="Running"
}
