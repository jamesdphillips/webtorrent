# A controlled transport may learn its first usable remote from an authenticated check.
function ice_await(s,p,q,c,limit,    i,passive){
	if(s["role"]!~/^(controlling|controlled)$/||s["prepared"]||p["n"]||s["local-count"]||s["remote-count"]||!c["local","n"]||limit<1||limit>4096||limit!=int(limit))return 0
	for(i=1;i<=c["local","n"];i++)if(c["local",i,"tcp"]=="passive")passive=1
	if(s["role"]=="controlling"&&!passive)return 0
	if(!ice_register(s,c))return 0
	if(!ice_prepare(s,p,q,limit))return 0
	ice_status(s,p);return s["state"]=="Running"
}
