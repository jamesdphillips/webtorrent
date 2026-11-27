BEGIN{
	init(4294967294)
	check(pr_send_queue(tx,0,0,0,0)&&pr_send_queue(tx,1,0,0,0)&&pr_send_queue(tx,2,0,0,0),"queue independent streams")
	rx["i-next",0,0]=4294967295
	n=fragment(0,0,4294967295,0,0,0,0);check(sctp_irx_put(rx,p,13,n)==1,"first stream prefix")
	check(pr_send_start(tx,2,1,0,0,0,0,0,1)==-1&&tx["next"]==4294967295,"same stream cannot interleave unordered message")
	n=fragment(1,1,0,1,0,1,255);check(sctp_irx_put(rx,p,13,n)==1&&sctp_irx_take(rx,1,1,b)==1&&b[1]==255,"other stream bypasses unfinished message")
	n=fragment(0,0,4294967295,0,1,1,10);check(tx[slot,"tsn"]==0,"TSN wraps independently of FSN")
	for(i=1;i<=n;i++)saved[i]=p[i];saved_n=n
	check(ack(1)==2&&tx["count"]==1&&!pr_send_close(tx,0)&&pr_send_close(tx,1),"unfinished receipt retains only missing tail")
	timeout=tx["due"];check(pr_send_tick(tx,timeout)==1&&pr_send_retry(tx,slot,timeout)==1,"lost interleaved tail retries")
	check(tx["cwnd"]==1044&&tx["flight"]==24&&tx[slot,"tsn"]==0,"I-DATA timeout uses chunk size and original TSN")
	check(sctp_irx_put(rx,saved,13,saved_n)==1&&sctp_irx_take(rx,0,0,b)==2&&b[1]==0&&b[2]==10&&b["mid"]==4294967295,"retried fragments deliver exact binary message")
	check(ack(timeout+1)==2&&pr_send_close(tx,0),"reliable message retires")
	now=timeout+2;n=fragment(2,0,0,1,0,1,13)
	check(sctp_irx_put(rx,p,13,n)==1&&sctp_irx_take(rx,0,1,b)==1&&b[1]==13&&b["mid"]==0,"unordered MID independent of ordered wrap")
	check(ack(timeout+3)==2&&pr_send_close(tx,2)&&!tx["messages"]&&!tx["count"]&&!rx["used"],"all sender and receiver state drains")
	check(!(("building",0) in tx)&&!(("building",1) in tx),"stream processing locks retire")
	print "PASS: interleaved sender, same-stream exclusion, binary reassembly, TSN/MID wrap and retry ("checks" checks)"
}
