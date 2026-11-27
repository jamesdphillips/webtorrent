BEGIN{
	init(0)
	rx["i-next",0,0]=rx["i-next",0,1]=4294967295
	for(m=0;m<3;m++)check(pr_send_queue(tx,m,2,10,0),"same stream queued message modes")
	check(pr_send_start(tx,0,1,0,0,0,4294967296,1,1)==-1&&tx["next"]==0,"MID overflow cannot assign TSN")
	for(m=0;m<3;m++){
		n=fragment(m,0,(m==1?0:4294967295),m==2,0,1,m)
		check(tx[slot,"tsn"]==m,"completed message permits next message in same stream")
	}
	check(pr_send_expire(tx,10)==3,"all three lost messages expire")
	n=pr_send_emit(tx,p,5001,5000,102,10,1200)
	check(n==36&&sctp_valid(p,n,102)&&sctp_iforward_fields(p,n,13,f)&&f["count"]==2,"two MID spaces yield two skip entries")
	for(i=1;i<=2;i++)check(f[i,"sid"]==0&&f[i,"mid"]==(f[i,"unordered"]?4294967295:0),"highest wrapped MID per ordered/unordered space")
	check(sctp_irx_forward(rx,p,n,13)==1&&sctp_irx_next(rx,0,0)==1&&sctp_irx_next(rx,0,1)==0,"receiver skips independent wrapped MID counters")
	check(ack(11)==2,"wrapped skips cumulatively acknowledged")
	for(m=0;m<3;m++)check(pr_send_close(tx,m),"wrapped message metadata retires")
	check(!tx["messages"]&&!tx["count"],"wrapped skip drains")
	init(0)
	check(pr_send_queue(tx,0,2,0,0)&&pr_send_start(tx,0,1,0,0,0,0,1,1)==-2&&tx["next"]==0&&pr_send_close(tx,0),"unsent expiry allocates no TSN or MID state")
	check(pr_send_queue(tx,1,2,10,0),"pending terminal ACK queue")
	n=fragment(1,0,0,0,0,0,1);check(sctp_irx_put(rx,p,13,n)==1&&ack(1)==2,"prefix cumulatively received")
	check(pr_send_expire(tx,10)==1&&tx[tx["head"],"virtual"],"new terminal is not on the wire yet")
	check(sctp_send_ack(tx,1,131072,g,0,11)==-2&&tx["failed"],"unemitted terminal cannot be acknowledged")
	check(pr_send_init(tx,0,65536,0)&&pr_send_queue(tx,0,0,0,0),"ordinary DATA mode init")
	check(pr_send_start(tx,0,1,0,0,0,65536,1,1)==-1&&tx["next"]==0,"ordinary DATA still rejects 32-bit sequence")
	print "PASS: I-FORWARD MID-space packing and wrap, limits, unsent expiry and terminal ACK safety ("checks" checks)"
}
