# Listener configuration is per DTLS transport, not per received INIT.
function assoc_listen(s,source,dest,outbound,inbound,now,pr,reset,idata,    key,h){
	if(idata=="")idata=0
	if((pr!=0&&pr!=1)||(reset!=0&&reset!=1)||!uint(idata,1))return 0
	if(!assoc_time(now)||outbound<1||outbound>65535||outbound!=int(outbound)||inbound<1||inbound>65535||inbound!=int(inbound)||!sctp_init(h,source,dest,1,0))return 0
	for(key in s)delete s[key]
	s["state"]="LISTEN";s["source"]=source;s["dest"]=dest
	s["outbound"]=outbound;s["inbound"]=inbound;s["clock"]=now
	s["offered-outbound"]=outbound;s["offered-inbound"]=inbound
	s["pr-offered"]=pr+0
	s["reset-offered"]=reset+0
	s["idata-offered"]=idata+0
	return 1
}
function assoc_init_valid(p,n,    len,at,size,type){
	if(!sctp_valid(p,n,0)||p[13]!=1)return 0
	len=be_get(p,15,2)
	if(len<20||n!=12+int((len+3)/4)*4||!be_get(p,17,4)||be_get(p,21,4)<1500||!be_get(p,25,2)||!be_get(p,27,2))return 0
	for(at=33;at<=12+len;at+=int((size+3)/4)*4){
		if(at+3>12+len)return 0
		type=be_get(p,at,2);size=be_get(p,at+2,2)
		if(size<4||at+size-1>12+len||type==5||type==6||type==11||type==12)return 0
	}
	return 1
}
# Emit 52 bytes for signing. Does not change listener state or retain peer data.
function assoc_offer(s,p,n,tag,tsn,now,b,    i,outbound,inbound,h,flags){
	if(s["state"]!="LISTEN"&&s["state"]!="COOKIE-WAIT"&&s["state"]!="COOKIE-ECHOED")return 0
	if(s["state"]!="LISTEN"){tag=s["tag"];tsn=s["tsn"]}
	if(!assoc_time(now)||now<s["clock"]||!assoc_init_valid(p,n)||be_get(p,1,2)!=s["dest"]||be_get(p,3,2)!=s["source"]||!sctp_init(h,s["source"],s["dest"],tag,tsn))return 0
	flags=assoc_capabilities(s,p,n);if(flags<0)return 0
	for(i in b)delete b[i]
	for(i=1;i<=52;i++)b[i]=0
	b[1]=87;b[2]=84;b[3]=83;b[4]=50
	be_put(b,5,now,8);be_put(b,13,flags,2);be_put(b,15,60000,2)
	be_put(b,17,s["source"],2);be_put(b,19,s["dest"],2)
	be_put(b,21,tag,4);be_put(b,25,be_get(p,17,4),4)
	be_put(b,29,tsn,4);be_put(b,33,be_get(p,29,4),4)
	outbound=be_get(p,27,2);if(outbound>s["offered-outbound"])outbound=s["offered-outbound"]
	inbound=be_get(p,25,2);if(inbound>s["offered-inbound"])inbound=s["offered-inbound"]
	be_put(b,37,outbound,2);be_put(b,39,inbound,2);be_put(b,41,be_get(p,21,4),4)
	if(s["state"]=="COOKIE-ECHOED"){be_put(b,45,s["local-tie"],4);be_put(b,49,s["peer-tie"],4)}
	return 52
}
# Signed cookie is 52 body bytes plus 32 HMAC bytes, isolated per DTLS transport.
function assoc_offer_packet(s,c,n,r,    i,size){
	if(n!=84||!assoc_body_valid(c)||s["source"]!=be_get(c,17,2)||s["dest"]!=be_get(c,19,2)||!sctp_init(r,be_get(c,17,2),be_get(c,19,2),be_get(c,21,4),be_get(c,29,4)))return 0
	be_put(r,5,be_get(c,25,4),4);r[13]=2;be_put(r,15,108,2)
	be_put(r,25,s["state"]=="LISTEN"?be_get(c,37,2):s["offered-outbound"],2)
	be_put(r,27,s["offered-inbound"],2)
	be_put(r,33,7,2);be_put(r,35,88,2)
	for(i=1;i<=84;i++){if(!(i in c)||c[i]<0||c[i]>255||c[i]!=int(c[i]))return 0;r[36+i]=c[i]}
	sctp_checksum(r,120);size=120
	if(s["pr-offered"])size=assoc_pr_append(r,size)
	return idata_extensions_append(r,size,s["reset-offered"],s["idata-offered"],s["idata-offered"]&&s["pr-offered"])
}
function assoc_cookie_extract(p,n,c,    i){
	if(!sctp_valid(p,n,-1)||p[13]!=10||be_get(p,15,2)!=88)return 0
	for(i in c)delete c[i]
	for(i=1;i<=84;i++)c[i]=p[16+i]
	return 84
}
