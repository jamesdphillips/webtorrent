function assoc_body_valid(b,    i){
	for(i=1;i<=52;i++)if(!(i in b)||b[i]<0||b[i]>255||b[i]!=int(b[i]))return 0
	return b[1]==87&&b[2]==84&&b[3]==83&&b[4]==50&&assoc_time(be_get(b,5,8))&&be_get(b,13,2)<=3&&be_get(b,15,2)==60000&&be_get(b,17,2)&&be_get(b,19,2)&&be_get(b,21,4)&&be_get(b,25,4)&&be_get(b,37,2)&&be_get(b,39,2)&&be_get(b,41,4)>=1500
}
function assoc_control(r,source,dest,tag,type,    i){
	for(i in r)delete r[i]
	for(i=1;i<=16;i++)r[i]=0
	be_put(r,1,source,2);be_put(r,3,dest,2);be_put(r,5,tag,4)
	r[13]=type;be_put(r,15,4,2);sctp_checksum(r,16)
	return 16
}
# Call only with authenticated cookie body. Positive: ACK; -3: stale ERROR; 0: discard.
function assoc_cookie_commit(s,b,p,n,now,r,    i,age,staleness,duplicate,matched,crossed){
	if(!assoc_time(now)||now<s["clock"]||!assoc_body_valid(b)||!sctp_valid(p,n,be_get(b,21,4))||p[13]!=10||be_get(p,15,2)!=88)return 0
	if(!assoc_flags_allowed(s,be_get(b,13,2)))return 0
	for(i=1;i<=52;i++)if(b[i]!=p[16+i])return 0
	if(be_get(p,1,2)!=be_get(b,19,2)||be_get(p,3,2)!=be_get(b,17,2)||s["source"]!=be_get(b,17,2)||s["dest"]!=be_get(b,19,2))return 0
	matched=("tag" in s)&&("peer-tag" in s)&&s["tag"]==be_get(b,21,4)&&s["peer-tag"]==be_get(b,25,4)
	duplicate=s["state"]=="ESTABLISHED"&&matched
	crossed=(s["state"]=="COOKIE-WAIT"||s["state"]=="COOKIE-ECHOED")&&s["tag"]==be_get(b,21,4)&&s["tsn"]==be_get(b,29,4)
	if(s["state"]!="LISTEN"&&!duplicate&&!crossed)return 0
	age=now-be_get(b,5,8);if(age<0)return 0
	if(age>60000&&!matched){
		assoc_control(r,s["source"],s["dest"],be_get(b,25,4),9)
		for(i=17;i<=24;i++)r[i]=0
		be_put(r,15,12,2);be_put(r,17,3,2);be_put(r,19,8,2)
		staleness=(age-60000)*1000;if(staleness>4294967295)staleness=4294967295
		be_put(r,21,staleness,4);sctp_checksum(r,24);return -3
	}
	if(!matched){
		s["tag"]=be_get(b,21,4);s["peer-tag"]=be_get(b,25,4)
		s["tsn"]=be_get(b,29,4);s["peer-tsn"]=be_get(b,33,4)
		s["outbound"]=be_get(b,37,2);s["inbound"]=be_get(b,39,2);s["window"]=be_get(b,41,4)
		s["pr"]=be_get(b,13,2)%2;s["reset"]=int(be_get(b,13,2)/2)%2
	}
	if(!duplicate){s["state"]="ESTABLISHED";s["clock"]=now;s["due"]=0}
	return assoc_control(r,s["source"],s["dest"],s["peer-tag"],11)
}
