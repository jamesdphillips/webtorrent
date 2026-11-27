# I-DATA payload, receipt and credit share one state. Validate CRC/tag first.
function sctp_irx_init(s,first,streams,capacity,slots,reserve){
	if(reserve=="")reserve=1
	if(!uint(slots,1024)||slots<1||!uint(reserve,slots)||reserve<1||!uint(capacity,4194304)||capacity<1||!sctp_rx_init(s,first,streams,(capacity>65536?65536:capacity)))return 0
	s["capacity"]=capacity
	s["i-reserve"]=reserve
	s["idata"]=1;s["pr"]=0;s["i-slots"]=slots;s["i-count"]=0;s["i-head"]="";return 1
}
function sctp_irx_key(sid,u,mid,generation){return sid SUBSEP u SUBSEP sprintf("%.0f",mid) (generation?SUBSEP 1:"")}
function sctp_irx_next(s,sid,u){return (("i-next",sid,u) in s?s["i-next",sid,u]:0)}
function sctp_irx_next_set(s,sid,u,next_mid,    floor,old){
	if(("i-abandoned",sid,u) in s){
		floor=s["i-abandoned",sid,u];old=sctp_irx_next(s,sid,u)
		if(u32_delta(old,floor)<2147483648&&u32_delta(next_mid,floor)>=2147483648)delete s["i-abandoned",sid,u]
	}
	s["i-next",sid,u]=next_mid
}
function sctp_irx_receipt(s,t,delta){
	s["seen",t]=1
	if(delta>u32_delta(s["high"],s["cum"]))s["high"]=t
	while(("seen",(s["cum"]+1)%4294967296) in s){s["cum"]=(s["cum"]+1)%4294967296;delete s["seen",s["cum"]]}
}
# 1 stored, 2 duplicate TSN, 0 no capacity/window, -1 malformed identity.
function sctp_irx_put(s,p,at,n,    f,len,t,delta,k,u,sid,mid,fsn,old,i,freed,drop,new,head,held,generation,next_mid){
	len=sctp_idata_fields(p,n,at,f)
	if(!s["idata"]||s["failed"]||!len)return -1
	t=f["tsn"];delta=u32_delta(t,s["cum"])
	if(!delta||delta>=2147483648||(("seen",t) in s)){
		if(s["dups"]<16)s["dup",++s["dups"]]=t
		return 2
	}
	if(delta>65535)return 0
	sid=f["sid"];u=f["unordered"];mid=f["mid"];fsn=f["fsn"]
	if(sid>=s["streams"]||(!f["begin"]&&!fsn))return -1
	held=(("defer",sid) in s)&&u32_delta(t,s["defer",sid])>0&&u32_delta(t,s["defer",sid])<2147483648
	generation=(s["i-gen",sid]+held)%2;next_mid=(held&&!s["i-reset",sid]?0:sctp_irx_next(s,sid,u))
	if((!held||s["i-reset",sid])&&(("i-abandoned",sid,u) in s)&&u32_delta(s["i-abandoned",sid,u],mid)<2147483648){sctp_irx_receipt(s,t,delta);return 1}
	if(fsn>=s["capacity"])return -1
	if(len>s["capacity"])return 0
	if(u32_delta(mid,next_mid)>=2147483648)return -1
	k=sctp_irx_key(sid,u,mid,generation);new=!(("i-size",k) in s)
	if(fsn>=65536||len>65536-(new?0:s["i-bytes",k]))return -1
	if(!new){
		if(s["i-delivered",k]||(("i-x",k,fsn) in s))return -1
		if((("i-end",k) in s&&fsn>s["i-end",k])||(f["end"]&&s["i-high",k]>fsn))return -1
	}
	if(new&&(s["i-count"]>=s["i-slots"]||(s["i-count"]>=s["i-slots"]-s["i-reserve"]&&mid!=next_mid)))return 0
	# Plan all evictions before changing either receipt or payload state.
	for(old=u32_delta(s["high"],s["cum"]);len>s["capacity"]-s["used"]+freed&&old>delta;old--){
		i=(s["cum"]+old)%4294967296
		if(("len",i) in s){drop[i]=1;freed+=s["len",i]}
	}
	if(len>s["capacity"]-s["used"]+freed)return 0
	for(i in drop)sctp_irx_forget(s,i,1,0)
	while(s["high"]!=s["cum"]&&!(("seen",s["high"]) in s))s["high"]=u32_delta(s["high"],1)
	if(!(("i-size",k) in s))sctp_irx_message(s,k,sid,u,mid,generation)
	head=s["i-fragment",k];s["i-frag-next",t]=head;if(length(head))s["i-frag-prev",head]=t
	s["i-fragment",k]=t
	s["i-key",t]=k;if(held)s["held",t]=1
	s["len",t]=len;s["sid",t]=sid;s["i-mid",t]=mid;s["i-u",t]=u;s["i-fsn",t]=fsn;s["i-flags",t]=2*f["begin"]+f["end"]
	for(i=1;i<=len;i++)s["b",t,i]=p[f["offset"]+i-1]
	s["i-x",k,fsn]=t;s["i-size",k]++;if(fsn>s["i-high",k])s["i-high",k]=fsn
	if(f["begin"]){s["i-begin",k]=1;s["i-ppid",k]=f["ppid"]}
	if(f["end"])s["i-end",k]=fsn
	s["i-bytes",k]+=len;s["used"]+=len;sctp_irx_receipt(s,t,delta)
	return 1
}
