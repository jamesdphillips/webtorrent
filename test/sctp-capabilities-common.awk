function check(ok,label){checks++;if(!ok){print "FAIL: SCTP capabilities "label>"/dev/stderr";exit 1}}
function peer_init(p,pr,reset,idata,forward,    n){
	n=sctp_init(p,5001,5000,202,100)
	if(pr)n=assoc_pr_append(p,n)
	n=idata_extensions_append(p,n,reset,idata,forward)
	check(n&&sctp_valid(p,n,0),"peer INIT wire");return n
}
function peer_ack(p,pr,reset,idata,forward,    n,i){
	n=sctp_init(p,5001,5000,202,100);p[13]=2;be_put(p,5,101,4);be_put(p,15,108,2)
	be_put(p,33,7,2);be_put(p,35,88,2)
	for(i=1;i<=84;i++)p[36+i]=i
	n=120;sctp_checksum(p,n)
	if(pr)n=assoc_pr_append(p,n)
	n=idata_extensions_append(p,n,reset,idata,forward)
	check(n&&sctp_valid(p,n,101),"peer INIT-ACK wire");return n
}
function flags_match(s,flags){return s["caps"]==flags&&s["pr"]==flags%2&&s["reset"]==int(flags/2)%2&&s["idata"]==int(flags/4)%2}
# Real HMAC signing/verification remains a transport boundary in this codec test.
function seal(b,c,    i){for(i=1;i<=84;i++)c[i]=(i<=52?b[i]:0)}
function echo(listener,body,p,    c,ack,n){
	seal(body,c);n=assoc_offer_packet(listener,c,84,ack)
	check(n&&sctp_valid(ack,n,202),"passive INIT-ACK wire")
	n=sctp_cookie_echo(ack,n,202,p)
	check(n==100&&sctp_valid(p,n,101),"COOKIE-ECHO wire");return n
}
