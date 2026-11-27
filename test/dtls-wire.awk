function check(ok,msg){tests++;if(!ok){print "FAIL:",msg >"/dev/stderr";exit 1}}
function record(b,kind,epoch,seq,len,version,    i){
	array_clear(b);for(i=1;i<=13+len;i++)b[i]=0
	b[1]=kind;be_put(b,2,version?version:65277,2);be_put(b,4,epoch,2);be_put(b,6,seq,6);be_put(b,12,len,2)
	return 13+len
}
function join(a,n,b,m,    i){for(i=1;i<=m;i++)a[n+i]=b[i];return n+m}
function prime(    n){
	array_clear(s);n=record(p,22,1,0,24,0)
	check(dtls_wire_track(s,p,n)==0,"protected Finished")
	n=record(p,23,1,1,56,0);check(dtls_wire_track(s,p,n)==1,"first application record")
}
function bad(b,n,    count,seq){
	count=s["count"];seq=s["seq"]
	check(dtls_wire_track(s,b,n)==-1&&s["failed"],"unsafe mapping latches failure")
	check(s["count"]==count&&s["seq"]==seq,"no partial application advance")
	n=record(q,23,1,seq+1,56,0)
	check(dtls_wire_track(s,q,n)==-1&&s["count"]==count,"cannot silently resynchronize")
}
BEGIN{
	n=record(p,22,0,9,12,65279);check(dtls_wire_track(s,p,n)==0,"cookie sequence may start above zero")
	n=record(p,22,0,9,12,65279);check(dtls_wire_track(s,p,n)==0,"epoch-zero cookie mirroring")
	n=record(p,22,1,0,24,0);check(dtls_wire_track(s,p,n)==0,"cipher switch")
	for(i=1;i<=4;i++){n=record(p,23,1,i,56,0);check(dtls_wire_track(s,p,n)==i,"ordinal " i)}
	n=record(p,24,1,5,24,0);check(dtls_wire_track(s,p,n)==0,"DTLS heartbeat is not application data")
	n=record(p,22,0,20,12,0);check(dtls_wire_track(s,p,n)==0&&s["seq"]==5,"old handshake epoch does not reset counter")
	n=record(p,23,1,6,56,0);check(dtls_wire_track(s,p,n)==5,"control record does not consume app ordinal")
	n=record(p,22,2,0,24,0);check(dtls_wire_track(s,p,n)==0,"new cipher epoch")
	n=record(p,22,1,7,24,0);check(dtls_wire_track(s,p,n)==0&&s["epoch"]==2,"old protected handshake record")
	n=record(p,23,2,1,56,0);check(dtls_wire_track(s,p,n)==6,"ordinal spans cipher epochs")
	for(mode=0;mode<16;mode++){
		prime();n=record(p,23,1,2,56,0)
		if(mode==0)n=12
		if(mode==1)n=65536
		if(mode==2)n=13.5
		if(mode==3)p[1]=19
		if(mode==4)p[1]=25
		if(mode==5)be_put(p,2,771,2)
		if(mode==6)delete p[n]
		if(mode==7)p[n]=256
		if(mode==8)p[n]=0.5
		if(mode==9)be_put(p,12,18433,2)
		if(mode==10)n--
		if(mode==11)be_put(p,6,3,6)
		if(mode==12)be_put(p,6,1,6)
		if(mode==13)be_put(p,4,0,2)
		if(mode==14){p[++n]=0}
		if(mode==15){be_put(p,4,3,2);be_put(p,6,0,6)}
		bad(p,n)
	}
	prime();n=record(p,23,1,2,56,0);m=record(q,23,1,3,56,0);n=join(p,n,q,m);bad(p,n)
	prime();n=record(p,22,1,2,24,0);m=record(q,23,1,3,56,0);n=join(p,n,q,m);bad(p,n)
	array_clear(s);n=record(p,22,0,9,12,0);m=record(q,20,0,10,1,0);n=join(p,n,q,m)
	m=record(q,22,1,0,24,0);n=join(p,n,q,m)
	check(dtls_wire_track(s,p,n)==0&&s["epoch"]==1&&!s["count"],"bundled handshake records work")
	prime();s["seq"]=281474976710654;n=record(p,23,1,281474976710655,56,0)
	check(dtls_wire_track(s,p,n)==2,"largest48-bit record sequence")
	n=record(p,23,1,0,56,0);bad(p,n)
	prime();s["count"]=9007199254740990;n=record(p,23,1,2,56,0)
	check(dtls_wire_track(s,p,n)==9007199254740991,"largest exact ordinal")
	n=record(p,23,1,3,56,0);bad(p,n)
	prime();n=record(p,22,2,0,24,0);check(dtls_wire_track(s,p,n)==0,"prepare old-epoch data rejection")
	n=record(p,23,1,2,56,0);bad(p,n)
	check(sctp_pmtu_init(pm,36,1200,4096,1,0),"probe state")
	id=sctp_pmtu_probe(pm,1200,0);check(id&&sctp_pmtu_wire(pm,1,id,1265,1,1),"pending emitted probe")
	check(sctp_pmtu_disable(pm,2)&&!sctp_pmtu_ack(pm,1,id,3),"cancellation rejects the pending probe ACK")
	print "PASS: local DTLS record ordinals, handshake epochs, gaps, replay, bundling and overflow (" tests " checks)"
}
