# Old and held messages use alternating generation keys, even for the same MID.
# 1 applied; 0 wait for old payload; -1 invalid/unready. Counters reset together.
function sctp_irx_reset(s,sid,    k,next_key,u){
	if(!s["idata"]||s["failed"]||!uint(sid,s["streams"]-1)||!(("defer",sid) in s)||u32_delta(s["cum"],s["defer",sid])>=2147483648)return -1
	if(s["i-reset",sid])return 1
	for(k=s["i-head"];length(k);k=s["i-link",k])if(s["i-sid",k]==sid&&s["i-gen",k]==s["i-gen",sid]&&s["i-bytes",k])return 0
	for(k=s["i-head"];length(k);k=next_key){
		next_key=s["i-link",k]
		if(s["i-sid",k]==sid&&s["i-gen",k]==s["i-gen",sid])sctp_irx_drop(s,k)
	}
	for(u=0;u<2;u++){s["i-next",sid,u]=0;delete s["i-skip",sid,u];delete s["i-abandoned",sid,u]}
	s["i-reset",sid]=1;return 1
}
function sctp_irx_release(s,sid,    key,t,count){
	if(!s["idata"]||s["failed"]||!uint(sid,s["streams"]-1)||!s["i-reset",sid])return -1
	for(key in s)if(index(key,"held" SUBSEP)==1){
		t=substr(key,length("held" SUBSEP)+1)+0
		if(s["sid",t]==sid){delete s[key];count++}
	}
	s["i-gen",sid]=1-s["i-gen",sid];delete s["i-reset",sid];delete s["defer",sid]
	return count+0
}
