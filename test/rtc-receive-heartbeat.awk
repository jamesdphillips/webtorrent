function fresh(mode){rx_ready=0;init(mode)}
function tick(t){if(t<now)t=now;now=t;app_tick()}
function reply(hex,change,    p,n,i){
	n=length(hex)/2;for(i=1;i<=n;i++)p[i]=hex_byte(hex,2*i-1)
	be_put(p,1,5001,2);be_put(p,3,5000,2);be_put(p,5,101,4);p[13]=5
	if(change)p[32]=(p[32]+1)%256
	sctp_checksum(p,n);deliver(p,n)
}
function request(len,kind,size,    p,n,i,before){
	n=sctp_frame(p,5001,5000,101,4,len)
	if(len>=8){be_put(p,17,kind,2);be_put(p,19,size,2)}
	for(i=21;i<13+len;i++)p[i]=255
	p[14]=255;sctp_checksum(p,n);before=emitted;deliver(p,n)
	return emitted-before
}
BEGIN{
	fresh(1);due=hb["next"];check(due>=30500&&due<=31500,"initial heartbeat jitter")
	tick(due-1);check(!emitted,"no early idle probe")
	tick(due);check(emitted==1&&out_type[1]==4&&hb["pending"],"idle heartbeat emitted")
	first=out_hex[emitted];check(length(first)==64,"heartbeat fixed opaque token")
	tx["errors"]=3;reply(first,1);check(hb["pending"]&&tx["errors"]==3,"wrong-token ACK ignored")
	reply(first,0);check(!hb["pending"]&&!tx["errors"]&&tx["srtt"]>0,"matching ACK clears errors and samples RTT")
	tx["errors"]=2;reply(first,0);check(tx["errors"]==2,"duplicate ACK ignored")
	tick(hb["next"]);lost=out_hex[emitted];tick(hb["due"])
	check(!hb["pending"]&&tx["errors"]==3&&tx["rto"]==2000,"heartbeat timeout shares errors and backs off RTO")
	tick(hb["next"]);current=out_hex[emitted];reply(lost,0)
	check(hb["pending"]&&tx["errors"]==3,"stale ACK cannot acknowledge a new probe")
	tx["count"]=1;reply(current,0);check(!hb["pending"]&&tx["errors"]==3,"ACK does not hide outstanding DATA failures")
	tx["count"]=0
	check(request(9,1,5)==1&&out_type[emitted]==5,"odd opaque heartbeat echoed")
	check(substr(out_hex[emitted],33,10)=="00010005ff","opaque heartbeat information unchanged")
	check(request(8,1,4)==1,"empty opaque heartbeat information allowed")
	check(!request(4,0,0),"missing heartbeat information discarded")
	check(!request(8,2,4),"wrong heartbeat parameter discarded")
	check(!request(8,1,3),"short parameter discarded")
	check(!request(8,1,8),"parameter overrun discarded")
	n=sctp_heartbeat(p,5001,5000,101,now,123,1200);before=emitted;deliver(p,n)
	check(emitted==before+1&&out_type[emitted]==5&&length(out_hex[emitted])==64&&!inbox["count"],"padded probe yields only a small heartbeat ACK")
	for(i=1;i<=20;i++)h[i]=p[12+i]
	for(i=13;i<=1180;i++)p[i]=p[i+20]
	for(i=1;i<=20;i++)p[1180+i]=h[i]
	p[14]=255;p[17]=255;sctp_checksum(p,n);before=emitted;deliver(p,n)
	check(emitted==before+1&&out_type[emitted]==5&&length(out_hex[emitted])==64&&!inbox["count"],"PAD first, arbitrary flags and bytes discarded; following heartbeat handled")
	association["state"]="COOKIE-ECHOED"
	check(request(8,1,4)==1,"heartbeat replied before COOKIE ACK")
	before=emitted;tick(now+100000);check(emitted==before,"no idle send before established")
	association["state"]="ESTABLISHED"
	for(i=0;i<11;i++){
		tick(hb["next"]);tick(hb["due"])
		if(association["state"]=="CLOSED")break
	}
	check(association["state"]=="CLOSED"&&out_type[emitted]==6,"excessive shared errors abort association")
	fresh(0);tx["next"]++;tick(10000);check(hb["next"]>40000,"new DATA defers idle probe")
	for(i=1;i<=3;i++){
		association["state"]=(i==1?"SHUTDOWN-SENT":i==2?"SHUTDOWN-ACK-SENT":"CLOSED")
		before=emitted;tick(now+100000);check(emitted==before,"shutdown discontinues idle probes")
	}
	fresh(1)
	for(i=1;i<=11;i++){
		tick(hb["next"]);tick(hb["due"])
		check(tx["rto"]<=60000,"heartbeat RTO cap")
		if(i<11)check(association["state"]=="ESTABLISHED","association retained below failure limit")
	}
	check(tx["errors"]==11&&association["state"]=="CLOSED","idle blackhole reaches failure threshold")
	print "PASS: SCTP idle probes, correlated ACKs, malformed requests, retry backoff, shared errors and shutdown ("checks" checks)"
}
