# Parse one INIT/INIT-ACK Supported Extensions parameter without publishing partial state.
function idata_extensions(p,n,out,    key,at,len,end,found,start,size,i){
	for(key in out)delete out[key]
	if(n<32||(p[13]!=1&&p[13]!=2))return 0
	end=12+be_get(p,15,2)
	if(end<32||12+int((end-12+3)/4)*4!=n)return 0
	for(at=33;at<=end;at+=int((len+3)/4)*4){
		if(at+3>end)return 0
		len=be_get(p,at+2,2);if(len<4||at+len-1>end)return 0
		if(be_get(p,at,2)==32776){if(found++)return 0;start=at+4;size=len-4}
	}
	if(found){out["present"]=1;for(i=0;i<size;i++)out[p[start+i]]=1}
	return 1
}
function idata_extensions_append(p,n,reset,interleave,forward,    offered,count,pad,i,pos){
	if(!uint(reset,1)||!uint(interleave,1)||!uint(forward,1)||(forward&&!interleave))return 0
	if(!sctp_valid(p,n,-1)||!idata_extensions(p,n,offered)||offered["present"])return 0
	count=reset+interleave+forward;if(!count)return n
	pad=int((4+count+3)/4)*4;if(n+pad>4096)return 0
	for(i=1;i<=pad;i++)p[n+i]=0
	be_put(p,n+1,32776,2);be_put(p,n+3,4+count,2);pos=n+5
	if(reset)p[pos++]=130
	if(interleave)p[pos++]=64
	if(forward)p[pos]=194
	be_put(p,15,n-12+4+count,2);sctp_checksum(p,n+pad);return n+pad
}
# Cookie bits: partial reliability=1, stream reset=2, interleaving=4.
function assoc_capabilities(s,p,n,    peer,pr,idata){
	pr=assoc_pr_offer(p,n);if(pr<0||!idata_extensions(p,n,peer))return -1
	idata=s["idata-offered"]&&peer[64]
	return (s["pr-offered"]&&pr&&(!idata||peer[194])?1:0)+2*(s["reset-offered"]&&peer[130])+4*idata
}
function assoc_set_flags(s,flags){s["caps"]=flags;s["pr"]=flags%2;s["reset"]=int(flags/2)%2;s["idata"]=int(flags/4)%2}
