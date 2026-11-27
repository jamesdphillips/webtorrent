BEGIN{
	codec=1
	check(sctp_pmtu_init(s,512,1200,4096,0,0),"init");t=0
	check(sctp_pmtu_tick(s,t)==1200&&s["mtu"]==512,"base candidate, conservative budget")
	old=begin(1200);save(s)
	check(!sctp_pmtu_ack(s,0,old,1)&&same(s),"no wire report, no confirmation")
	check(!sctp_pmtu_wire(s,1,old,1265,1,1)&&same(s),"wrong path")
	check(!sctp_pmtu_wire(s,0,old+1,1265,1,1)&&same(s),"wrong token")
	check(!sctp_pmtu_wire(s,0,old,1199,1,1)&&same(s),"short report")
	check(!sctp_pmtu_wire(s,0,old,1265,1,16000)&&same(s),"late wire")
	check(sctp_pmtu_wire(s,0,old,1265,1,1),"bind emitted packet")
	check(!sctp_pmtu_wire(s,0,old,1266,1,2)&&s["state"]=="DISABLED","conflicting report cancels probing")
	check(!sctp_pmtu_ack(s,0,old,2),"ambiguous size cannot confirm")
	check(sctp_pmtu_restart(s,2),"restore trustworthy carrier");t=2;old=begin(1200)
	check(sctp_pmtu_wire(s,0,old,1265,1,3)&&sctp_pmtu_ack(s,0,old,4),"base confirmed");t=4
	check(s["state"]=="SEARCHING"&&s["mtu"]==1200&&s["mtu-wire"]==1265,"confirmed budget")
	check(!sctp_pmtu_ack(s,0,old,t+1),"duplicate ack")
	size=sctp_pmtu_tick(s,t);check(size==1500,"growth")
	old=begin(size);check(sctp_pmtu_tick(s,t+15999)==0&&s["tries"]==0,"timer lower bound")
	t+=16000;check(sctp_pmtu_tick(s,t)==size&&s["tries"]==1&&!s["pending"],"retry invalidates old token")
	newer=begin(size);save(s);check(newer>old&&!sctp_pmtu_ack(s,0,old,t+1)&&same(s),"stale ack")
	check(sctp_pmtu_wire(s,0,newer,size+65,1,t+1)&&sctp_pmtu_ack(s,0,newer,t+2),"retry succeeds");t+=2
	check(s["tries"]==0,"success resets consecutive failures")
	while(s["state"]=="SEARCHING"){size=sctp_pmtu_tick(s,t);check(size>s["mtu"]&&size<=4096&&size%4==0,"growth bounds");accept(size)}
	check(s["mtu"]==4096&&s["state"]=="SEARCH_COMPLETE","maximum")
	check(!sctp_pmtu_tick(s,t+599999),"no confirmation timer")
	check(!sctp_pmtu_tick(s,t+600000)&&s["state"]=="SEARCH_COMPLETE","no pointless probe at cap");t+=600000
	check(sctp_pmtu_path(s,512,1200,4096,1,t),"new path")
	check(s["state"]=="BASE"&&s["mtu"]==512&&!s["mtu-wire"],"path clears learned size")
	newer=begin(1200);save(s);check(!sctp_pmtu_wire(s,0,newer,1265,1,t+1)&&same(s),"old path report")
	check(sctp_pmtu_restart(s,t+1),"blackhole restart");t++
	old=newer;newer=begin(1200);check(newer>old&&!sctp_pmtu_ack(s,1,old,t+1),"blackhole invalidates old nonce")
	check(sctp_pmtu_wire(s,1,newer,1265,1,t+1)&&sctp_pmtu_ack(s,1,newer,t+2),"reconfirm base");t+=2
	size=sctp_pmtu_tick(s,t)
	for(i=1;i<=3;i++)lose(size)
	check(s["state"]=="SEARCH_COMPLETE"&&s["mtu"]==1200&&s["tries"]==3,"three losses stop search")
	check(!sctp_pmtu_tick(s,t+599999),"raise waits600 seconds")
	check(sctp_pmtu_tick(s,t+600000)==1500&&s["state"]=="SEARCHING"&&s["tries"]==0,"raise resumes search");t+=600000
	check(sctp_pmtu_init(s,512,1200,4096,4,0),"error init");t=0
	for(i=1;i<=3;i++)lose(1200)
	check(s["state"]=="ERROR"&&s["target"]==512&&s["mtu"]==512,"base failure falls back")
	accept(512);check(s["state"]=="ERROR"&&s["target"]==1200&&s["mtu-wire"]==577,"minimum then retry base")
	for(i=1;i<=3;i++)lose(1200)
	check(s["state"]=="ERROR"&&s["target"]==512,"failed base retries minimum")
	for(i=1;i<=3;i++)lose(512)
	check(s["state"]=="DISABLED"&&!sctp_pmtu_tick(s,t+1)&&!sctp_pmtu_probe(s,512,t+1),"failed minimum disables probing");t++
	check(sctp_pmtu_restart(s,t),"confirmed connectivity can restart")
	accept(1200);check(s["state"]=="SEARCHING","recovery")
	save(s);check(sctp_pmtu_tick(s,t-1)==-1&&same(s),"backward clock atomic")
	check(!sctp_pmtu_path(s,512,1200,4096,4,t)&&same(s),"same path cannot discard state")
	check(!sctp_pmtu_probe(s,1200,t)&&same(s),"search must increase")
	check(!sctp_pmtu_probe(s,4097,t)&&same(s),"oversized probe")
	check(!sctp_pmtu_probe(s,1501,t)&&same(s),"unaligned probe")
	check(!sctp_pmtu_init(s,512,511,4096,0,0)&&same(s),"bad init atomic")
	print "PASS: PMTU states, confirmed packet binding, stale/path rejection, losses, recovery and raise timer (" tests " checks)"
}
