# Advance over skipped MIDs, retaining complete stranded messages for delivery.
function sctp_irx_advance(s,sid,u,    origin,limit,best,mid,k,following,d){
	if(!(("i-skip",sid,u) in s))return
	origin=sctp_irx_next(s,sid,u);limit=u32_delta(s["i-skip",sid,u],origin)
	if(limit>=2147483648){delete s["i-skip",sid,u];return}
	best=limit+1;mid=(s["i-skip",sid,u]+1)%4294967296
	for(k=s["i-head"];length(k);k=following){
		following=s["i-link",k]
		if(s["i-sid",k]!=sid||s["i-order",k]!=u||s["i-gen",k]!=(s["i-gen",sid]+s["i-reset",sid])%2)continue
		d=u32_delta(s["i-id",k],origin)
		if(d>limit)continue
		if(s["i-delivered",k])sctp_irx_drop(s,k)
		else if(sctp_irx_ready(s,k)&&d<best){best=d;mid=s["i-id",k]}
	}
	sctp_irx_next_set(s,sid,u,mid)
	if(best>limit)delete s["i-skip",sid,u]
}
# Caller validates CRC/tag and negotiates PR/I-DATA before this entry point.
# 1 applied; 2 stale (send a SACK); -1 invalid, without publishing state.
function sctp_irx_forward(s,p,n,at,    f,i,sid,u,mid,next_mid,d,key,want,cum,k,following,t,parts,chunk_next){
	if(!("idata" in s)||!s["idata"]||!("pr" in s)||!s["pr"]||(("failed" in s)&&s["failed"])||!sctp_iforward_fields(p,n,at,f))return -1
	cum=f["cum"];d=u32_delta(cum,s["cum"])
	if(d==2147483648)return -1
	if(!d||d>=2147483648)return 2
	for(i=1;i<=f["count"];i++){
		sid=f[i,"sid"];u=f[i,"unordered"];mid=f[i,"mid"]
		if(sid>=s["streams"])return -1
		key=sid SUBSEP u;next_mid=sctp_irx_next(s,sid,u);d=u32_delta(mid,next_mid)
		if(d==2147483648)return -1
		if(d<2147483648&&(!(key in want)||d>u32_delta(want[key],next_mid)))want[key]=mid
	}
	for(key in want){split(key,parts,SUBSEP);sid=parts[1];u=parts[2]
		if(!(("i-skip",sid,u) in s)||u32_delta(want[key],sctp_irx_next(s,sid,u))>u32_delta(s["i-skip",sid,u],sctp_irx_next(s,sid,u)))s["i-skip",sid,u]=want[key]
		s["i-abandoned",sid,u]=s["i-skip",sid,u]
	}
	for(k=s["i-head"];length(k);k=following){
		following=s["i-link",k];sid=s["i-sid",k];u=s["i-order",k];mid=s["i-id",k]
		if(s["i-gen",k]!=(s["i-gen",sid]+s["i-reset",sid])%2)continue
		if(!(("i-skip",sid,u) in s)||u32_delta(s["i-skip",sid,u],mid)>=2147483648||sctp_irx_ready(s,k))continue
		for(t=s["i-fragment",k];length(t);t=chunk_next){chunk_next=s["i-frag-next",t];sctp_irx_forget(s,t,0,1)}
		sctp_irx_drop(s,k)
	}
	for(key in s)if(index(key,"seen" SUBSEP)==1){t=substr(key,length("seen" SUBSEP)+1)+0;if(u32_delta(cum,t)<2147483648)delete s[key]}
	s["cum"]=cum
	while(("seen",(s["cum"]+1)%4294967296) in s){s["cum"]=(s["cum"]+1)%4294967296;delete s["seen",s["cum"]]}
	if(u32_delta(s["cum"],s["high"])<2147483648)s["high"]=s["cum"]
	for(key in want){split(key,parts,SUBSEP);sctp_irx_advance(s,parts[1],parts[2])}
	return 1
}
function sctp_irx_forward_take(s,sid,u,out,    n){sctp_irx_advance(s,sid,u);n=sctp_irx_take(s,sid,u,out);sctp_irx_advance(s,sid,u);return n}
