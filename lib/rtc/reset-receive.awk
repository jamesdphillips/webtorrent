function sr_identity(d,    i,j,text,type){
	for(i=1;i<=d["count"];i++){
		type=d[i,"type"];if(type==16)continue
		text=text "/"type":"sprintf("%.0f",d[i,"seq"])
		if(type==13)text=text":"sprintf("%.0f",d[i,"response"])":"sprintf("%.0f",d[i,"last"])
		if(type==13||type==14)for(j=1;j<=d[i,"count"];j++)text=text","d[i,j]
		if(type>=17)text=text":"d[i,"add"]
	}
	return text
}
function sr_urgent(s,d,result,cum,next_tsn,    i,k){
	s["urgent-count"]=0
	for(i=1;i<=d["count"];i++)if(d[i,"type"]!=16){
		k=++s["urgent-count"];s["urgent",k,"seq"]=d[i,"seq"];s["urgent",k,"result"]=result
		s["urgent",k,"tsns"]=(d[i,"type"]==15)
		if(d[i,"type"]==15){s["urgent",k,"sender"]=next_tsn;s["urgent",k,"receiver"]=(cum+2147483649)%4294967296}
	}
	return 3
}
# D must come from sr_parse. NEXT is the caller's next local DATA TSN.
# 1 new request; 2 duplicate; 3 error response; 0 responses only; -1 invalid call.
function sr_input(s,d,cum,next_tsn,now,    i,j,k,type,expected,signature,key,limit,valid){
	if(!sr_time(s,now)||!sr_uint(cum,4294967295)||!sr_uint(next_tsn,4294967295))return -1
	s["clock"]=now;expected=s["peer-next"];signature=sr_identity(d)
	for(i=1;i<=d["count"];i++)if(d[i,"type"]==16&&!d[i,"tsns"])sr_response(s,d[i,"seq"],d[i,"result"],now)
	if(signature=="")return 0
	if(signature==s["peer-signature"]){s["reply-ready"]=1;return 2}
	for(i=1;i<=d["count"];i++)if(d[i,"type"]!=16){
		if(d[i,"seq"]!=expected)return sr_urgent(s,d,5,cum,next_tsn)
		expected=(expected+1)%4294967296
	}
	if(s["receive-pending"]||s["want-pending"]||s["peer-local"])return sr_urgent(s,d,4,cum,next_tsn)
	for(key in s)if(index(key,"peer-cache" SUBSEP)==1||index(key,"receive-id" SUBSEP)==1||index(key,"want-id" SUBSEP)==1)delete s[key]
	s["peer-signature"]=signature;s["peer-next"]=expected;s["peer-count"]=0;s["reply-ready"]=1
	for(i=1;i<=d["count"];i++){
		type=d[i,"type"];if(type==16)continue
		k=++s["peer-count"];s["peer-cache",k,"type"]=16;s["peer-cache",k,"seq"]=d[i,"seq"];s["peer-cache",k,"result"]=2
		if(type==15){
			s["peer-cache",k,"tsns"]=1;s["peer-cache",k,"sender"]=next_tsn
			s["peer-cache",k,"receiver"]=(cum+2147483649)%4294967296
		}
		if(type!=13&&type!=14)continue
		limit=(type==13?s["inbound"]:s["outbound"]);valid=(d[i,"count"]<=64)
		if(type==13&&s["deny-receive"])valid=0
		for(j=1;j<=d[i,"count"];j++)if(d[i,j]>=limit)valid=0
		if(!valid)continue
		if(type==13){
			sr_implicit(s,d[i,"response"],now)
			s["receive-pending"]=1;s["receive-index"]=k;s["receive-last"]=d[i,"last"];s["receive-count"]=d[i,"count"]
			for(j=1;j<=d[i,"count"];j++)s["receive-id",j]=d[i,j]
			s["peer-cache",k,"result"]=6
		}else if(sr_covered(s,d,i))s["peer-cache",k,"result"]=0
		else{
			s["want-pending"]=1;s["want-index"]=k;s["want-seq"]=d[i,"seq"];s["want-count"]=d[i,"count"]
			for(j=1;j<=d[i,"count"];j++)s["want-id",j]=d[i,j]
			s["peer-cache",k,"type"]=0
		}
	}
	return 1
}
