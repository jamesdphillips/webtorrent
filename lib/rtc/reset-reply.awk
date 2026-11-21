# Cache exactly the first emitted request packet, including a bundled response.
function sr_record(s,p,n,source,dest,tag,now,    i){
	s["wire-size"]=n;s["source"]=source;s["dest"]=dest;s["tag"]=tag
	for(i=1;i<=n;i++)s["wire",i]=p[i]
	s["clock"]=now;s["emit"]=0;s["due"]=now+s["rto"]
}
function sr_reply(s,out,source,dest,tag,now,    d,i,key,part,n,urgent){
	if(!sr_time(s,now))return 0
	urgent=s["urgent-count"]
	if(urgent){
		d["count"]=urgent
		for(i=1;i<=urgent;i++){
			d[i,"type"]=16;d[i,"seq"]=s["urgent",i,"seq"];d[i,"result"]=s["urgent",i,"result"]
			d[i,"tsns"]=s["urgent",i,"tsns"];d[i,"sender"]=s["urgent",i,"sender"];d[i,"receiver"]=s["urgent",i,"receiver"]
		}
	}else{
		if(!s["reply-ready"])return 0
		for(i=1;i<=s["peer-count"];i++){
			if(!s["peer-cache",i,"type"])continue
			part=++d["count"]
			for(key in s)if(index(key,"peer-cache" SUBSEP i SUBSEP)==1)d[part,substr(key,length("peer-cache" SUBSEP i SUBSEP)+1)]=s[key]
		}
	}
	if(!d["count"])return 0
	if(s["peer-local"]&&!urgent&&(!s["pending"]||s["wire-size"]))return 0
	n=sr_encode(out,source,dest,tag,d);if(!n)return 0
	if(urgent)s["urgent-count"]=0
	else{
		if(s["peer-local"]){sr_record(s,out,n,source,dest,tag,now);s["peer-local"]=0}
		s["reply-ready"]=0
	}
	s["clock"]=now;return n
}
