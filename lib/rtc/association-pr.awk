# Return -1 for malformed support parameters, otherwise the peer support bit.
function assoc_pr_offer(p,n,    at,size,end,found){
	end=12+be_get(p,15,2)
	if(end>n||end<32)return -1
	for(at=33;at<=end;at+=int((size+3)/4)*4){
		if(at+3>end)return -1
		size=be_get(p,at+2,2)
		if(size<4||at+size-1>end)return -1
		if(be_get(p,at,2)==49152){if(size!=4||found)return -1;found=1}
	}
	return found+0
}
function assoc_pr_append(p,n){
	be_put(p,n+1,49152,2);be_put(p,n+3,4,2)
	be_put(p,15,n-8,2);sctp_checksum(p,n+4)
	return n+4
}
# Shared Supported Extensions parser; only reset is offered by live channels.
function assoc_reset_offer(p,n,    offered){return idata_extensions(p,n,offered)?!!offered[130]:-1}
function assoc_reset_append(p,n){return idata_extensions_append(p,n,1,0,0)}
function assoc_flags_allowed(s,flags){return flags%2<=s["pr-offered"]&&int(flags/2)%2<=s["reset-offered"]}
