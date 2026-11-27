function sctp_irx_message(s,k,sid,u,mid,generation,    head){
	s["i-size",k]=0;s["i-bytes",k]=0;s["i-high",k]=0;s["i-sid",k]=sid;s["i-order",k]=u;s["i-id",k]=mid;s["i-fragment",k]=""
	s["i-gen",k]=generation
	head=s["i-head"];s["i-link",k]=head;if(length(head))s["i-prev",head]=k
	s["i-head"]=k;s["i-count"]++
}
function sctp_irx_drop(s,k,    previous,following,i,keys){
	previous=s["i-prev",k];following=s["i-link",k]
	if(length(previous))s["i-link",previous]=following;else s["i-head"]=following
	if(length(following))s["i-prev",following]=previous
	split("i-size i-high i-sid i-order i-id i-link i-prev i-begin i-end i-ppid i-delivered i-fragment i-bytes i-gen",keys," ")
	for(i in keys)delete s[keys[i],k]
	s["i-count"]--
}
# Delivered gaps retain receipt markers. Only non-cumulative payload is evicted.
function sctp_irx_forget(s,t,revoke,keep,    k,fsn,i,bits,previous,following){
	if(!(("len",t) in s))return
	k=s["i-key",t];fsn=s["i-fsn",t];bits=s["i-flags",t]
	previous=s["i-frag-prev",t];following=s["i-frag-next",t]
	if(length(previous))s["i-frag-next",previous]=following;else s["i-fragment",k]=following
	if(length(following))s["i-frag-prev",following]=previous
	delete s["i-frag-prev",t];delete s["i-frag-next",t]
	for(i=1;i<=s["len",t];i++)delete s["b",t,i]
	s["i-bytes",k]-=s["len",t];s["used"]-=s["len",t];s["i-size",k]--;delete s["i-x",k,fsn]
	delete s["len",t];delete s["sid",t];delete s["i-mid",t];delete s["i-u",t];delete s["i-fsn",t];delete s["i-flags",t]
	delete s["i-key",t];delete s["held",t]
	if(bits>=2)delete s["i-begin",k]
	if(bits%2)delete s["i-end",k]
	if(!keep&&!s["i-size",k])sctp_irx_drop(s,k)
	if(revoke)delete s["seen",t]
}
function sctp_irx_ready(s,k){return s["i-begin",k]&&(("i-end",k) in s)&&s["i-size",k]==s["i-end",k]+1}
function sctp_irx_take(s,sid,u,out,    key,k,mid,fsn,last,t,j,total,next_mid){
	for(key in out)delete out[key]
	if(!s["idata"]||s["failed"]||!uint(sid,s["streams"]-1)||!uint(u,1))return -1
	mid=s["i-next",sid,u]+0;k=sctp_irx_key(sid,u,mid,s["i-gen",sid])
	if(u){
		for(k=s["i-head"];length(k);k=s["i-link",k])if(s["i-sid",k]==sid&&s["i-gen",k]==s["i-gen",sid]&&s["i-order",k]&&!s["i-delivered",k]&&sctp_irx_ready(s,k))break
	}
	if(!length(k)||!sctp_irx_ready(s,k))return 0
	mid=s["i-id",k];last=s["i-end",k]
	out["stream"]=sid;out["mid"]=mid;out["unordered"]=u;out["ppid"]=s["i-ppid",k]
	for(fsn=0;fsn<=last;fsn++){
		t=s["i-x",k,fsn]
		for(j=1;j<=s["len",t];j++)out[++total]=s["b",t,j]
		sctp_irx_forget(s,t,0,1)
	}
	if(!u){sctp_irx_drop(s,k);sctp_irx_next_set(s,sid,u,(mid+1)%4294967296)}
	else{
		s["i-delivered",k]=1
		while(1){
			k=sctp_irx_key(sid,u,s["i-next",sid,u]+0,s["i-gen",sid])
			if(!s["i-delivered",k])break
			next_mid=(s["i-id",k]+1)%4294967296;sctp_irx_drop(s,k);sctp_irx_next_set(s,sid,u,next_mid)
		}
	}
	return total
}
