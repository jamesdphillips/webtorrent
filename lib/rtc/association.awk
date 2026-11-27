# Active SCTP setup over one DTLS transport. Passive setup/restart remain separate.
function assoc_time(now){return now>=0&&now<=9007199254680991&&now==int(now)}
function assoc_start(s,h,source,dest,tag,tsn,outbound,inbound,now,pr,reset,idata,    key,n){
	if(idata=="")idata=0
	if((pr!=0&&pr!=1)||(reset!=0&&reset!=1)||!uint(idata,1))return 0
	if(!assoc_time(now)||outbound<1||outbound>65535||outbound!=int(outbound)||inbound<1||inbound>65535||inbound!=int(inbound))return 0
	n=sctp_init(h,source,dest,tag,tsn);if(!n)return 0
	be_put(h,25,outbound,2);be_put(h,27,inbound,2);sctp_checksum(h,n)
	if(pr)n=assoc_pr_append(h,n)
	n=idata_extensions_append(h,n,reset,idata,idata&&pr)
	for(key in s)delete s[key]
	s["source"]=source;s["dest"]=dest;s["tag"]=tag;s["tsn"]=tsn
	s["outbound"]=outbound;s["inbound"]=inbound;s["clock"]=now
	s["offered-outbound"]=outbound;s["offered-inbound"]=inbound
	s["pr-offered"]=pr+0
	s["reset-offered"]=reset+0
	s["idata-offered"]=idata+0
	s["state"]="COOKIE-WAIT";s["rto"]=1000;s["due"]=now+1000;s["size"]=n
	return n
}
# Positive: COOKIE-ECHO bytes; -2: became established; -1: closed; 0: ignore.
function assoc_receive(s,h,p,n,now,r,    size,i,streams,flags){
	if(!assoc_time(now)||now<s["clock"]||!sctp_valid(p,n,s["tag"])||be_get(p,1,2)!=s["dest"]||be_get(p,3,2)!=s["source"])return 0
	if(p[13]==2){
		if(s["state"]!="COOKIE-WAIT"||be_get(p,15,2)<20||n!=12+int((be_get(p,15,2)+3)/4)*4)return 0
		if(!be_get(p,17,4)||!be_get(p,25,2)||!be_get(p,27,2)||be_get(p,25,2)>s["inbound"]){
			s["state"]="CLOSED";s["due"]=0;return -1
		}
		if(be_get(p,21,4)<1500)return 0
		size=sctp_cookie_echo(p,n,s["tag"],r);if(!size)return 0
		flags=assoc_capabilities(s,p,n);if(flags<0)return 0
		assoc_set_flags(s,flags)
		s["peer-tag"]=be_get(p,17,4);s["peer-tsn"]=be_get(p,29,4);s["window"]=be_get(p,21,4)
		s["local-tie"]=s["tag"];s["peer-tie"]=s["peer-tag"]
		streams=be_get(p,27,2);if(streams<s["outbound"])s["outbound"]=streams
		s["inbound"]=be_get(p,25,2)
		for(i in h)delete h[i]
		for(i=1;i<=size;i++)h[i]=r[i]
		s["size"]=size;s["state"]="COOKIE-ECHOED";s["clock"]=now
		s["due"]=now+s["rto"];s["retries"]=0
		return size
	}
	if(p[13]==11&&be_get(p,15,2)==4&&s["state"]=="COOKIE-ECHOED"){
		s["state"]="ESTABLISHED";s["clock"]=now;s["due"]=0;return -2
	}
	return 0
}
# Positive: retransmit exactly the saved packet; -1: exhausted; 0: wait.
function assoc_tick(s,now){
	if(!assoc_time(now)||now<s["clock"])return -1
	s["clock"]=now
	if(s["state"]!="COOKIE-WAIT"&&s["state"]!="COOKIE-ECHOED")return 0
	if(now<s["due"])return 0
	if(s["retries"]>=8){s["state"]="CLOSED";s["due"]=0;return -1}
	s["retries"]++;s["rto"]*=2;if(s["rto"]>60000)s["rto"]=60000
	s["due"]=now+s["rto"]
	return s["size"]
}
