# The caller negotiates RE-CONFIG support and freezes affected SSN assignment.
function sr_init(s,first,peer,outbound,inbound,now,    key){
	if(!sr_uint(first,4294967295)||!sr_uint(peer,4294967295)||!sr_uint(outbound,65535)||!outbound||!sr_uint(inbound,65535)||!inbound||!sr_uint(now,9007199254680991))return 0
	for(key in s)delete s[key]
	s["ready"]=1;s["next"]=first;s["peer-next"]=peer;s["outbound"]=outbound;s["inbound"]=inbound;s["clock"]=now
	return 1
}
function sr_time(s,now){return s["ready"]&&!s["failed"]&&sr_uint(now,9007199254680991)&&now>=s["clock"]}
function sr_begin(s,type,ids,count,last,now,rto,response,    i,limit){
	if(!sr_time(s,now)||s["pending"]||s["complete"]||(type!=13&&type!=14)||!sr_uint(count,64)||!sr_uint(last,4294967295)||rto<=0||rto>60000||rto!=rto+0)return 0
	limit=(type==13?s["outbound"]:s["inbound"])
	for(i=1;i<=count;i++)if(!(i in ids)||!sr_uint(ids[i],limit-1))return 0
	if(response=="")response=(s["peer-next"]+4294967295)%4294967296
	if(!sr_uint(response,4294967295))return 0
	for(i=1;i<=s["count"];i++)delete s["id",i]
	for(i=1;i<=s["wire-size"];i++)delete s["wire",i]
	s["type"]=type;s["count"]=count;s["last"]=last;s["response"]=response
	for(i=1;i<=count;i++)s["id",i]=ids[i]
	s["seq"]=s["next"];s["next"]=(s["next"]+1)%4294967296
	s["pending"]=s["emit"]=1;s["clock"]=now;s["rto"]=rto
	s["due"]=s["in-progress"]=s["retries"]=s["wire-size"]=0
	return 1
}
function sr_blocked(s,sid,    i){
	if((!s["pending"]&&!s["complete"])||s["type"]!=13)return 0
	if(!s["count"])return 1
	for(i=1;i<=s["count"];i++)if(s["id",i]==sid)return 1
	return 0
}
function sr_emit(s,out,source,dest,tag,now,    d,i,n,key){
	if(!sr_time(s,now)||!s["pending"]||!s["emit"]||s["peer-local"])return 0
	if(s["wire-size"]){
		if(source!=s["source"]||dest!=s["dest"]||tag!=s["tag"])return 0
		n=s["wire-size"]
		for(key in out)delete out[key]
		for(i=1;i<=n;i++)out[i]=s["wire",i]
	}else{
		d["count"]=1;d[1,"type"]=s["type"];d[1,"seq"]=s["seq"]
		d[1,"response"]=s["response"];d[1,"last"]=s["last"];d[1,"count"]=s["count"]
		for(i=1;i<=s["count"];i++)d[1,i]=s["id",i]
		n=sr_encode(out,source,dest,tag,d);if(!n)return 0
		for(i=1;i<=n;i++)s["wire",i]=out[i]
		s["wire-size"]=n;s["source"]=source;s["dest"]=dest;s["tag"]=tag
	}
	s["clock"]=now;s["emit"]=0;s["due"]=now+s["rto"];return n
}
