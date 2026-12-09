function exact_data(sid,size,    i,b){
	check(sctp_rx_take(peer,sid,b)==size,"DATA receive size")
	for(i=1;i<=size;i++)check(b[i]==(i+sid)%256,"DATA receive byte")
}
BEGIN{
	init(0);queue(0,2049,128);tx["window"]=tx["advertised"]=17
	check(app_pump()==0&&!emitted,"small nonzero window waits for existing credit deadline")
	now=aq["credit-due"];check(app_pump()==1&&aq[1,"sent"]==17,"window-limited first fragment")
	queue(2,1,65535)
	check(app_pump()==0&&emitted==1,"blocked active DATA consumes no further service")
	acknowledge();tx["window"]=tx["advertised"]=131072;drain()
	check(trace[2,"sid"]==0&&trace[3,"sid"]==0&&trace[4,"sid"]==2,"credit recovery retains active DATA before late flow")
	exact_data(0,2049);exact_data(2,1)
	init(0);queue(0,2048,256);drop=2
	check(app_pump()==2,"DATA retry fixture emits two fragments");acknowledge()
	queue(2,17,1024);now=tx["due"]
	check(pr_send_tick(tx,now)==1&&app_pump()>=1,"DATA retry due")
	check(trace[3,"hex"]==trace[2,"hex"],"DATA retry preserves complete wire packet")
	acknowledge();drain();exact_data(0,2048);exact_data(2,17)
	init(0);peer["pr"]=1;queue(0,4097,128);tx["m",1,"policy"]=2;tx["m",1,"value"]=1
	check(app_pump()==4,"timed DATA is partially emitted")
	queue(2,17,1024);now=1
	check(pr_send_expire(tx,now)==1,"partially emitted DATA expires")
	check(app_pump()>0&&aq["dropped"]==1,"abandonment releases active DATA")
	# The peer processes FORWARD-TSN independently before acknowledging the new flow.
	for(i=1;i<=emitted;i++)if(hex_byte(trace[i,"hex"],25)==192){
		n=app_hex(trace[i,"hex"],p);check(pr_rx_packet(peer,p,n,13)>0,"DATA abandonment advances peer")
	}
	acknowledge();drain();exact_data(2,17)
	check(!wq["count"]&&!tx["messages"]&&aq["dropped"]==1,"abandonment leaves no queue or scheduler ownership")
	init(0);check(app_open(0,"-","-","rexmit",0),"DATA DCEP OPEN queued")
	queue(2,4097,128);queue(4,17,1024);drain()
	check(sctp_rx_take(peer,0,b)==12&&b["ppid"]==50&&be_get(b,3,2)==256,"DATA DCEP remains reliable and advertises priority")
	check(!aq["dropped"],"reliable DCEP never inherits channel retransmission policy")
	exact_data(2,4097);exact_data(4,17)
	print "PASS: DATA WFQ credit pressure, immutable retry, abandonment and reliable DCEP ("checks" checks)"
}
