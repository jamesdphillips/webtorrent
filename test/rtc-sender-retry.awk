BEGIN{
	init(1);queue(0,2048,256);drop=2
	check(app_pump()==2&&emitted==2,"two fragments emitted; tail is lost")
	acknowledge();check(tx["count"]==1&&aq[1,"fsn"]==2&&!wq["count"],"acknowledged prefix frees its slot")
	now=tx["due"];check(pr_send_tick(tx,now)==1,"tail retry deadline")
	check(app_pump()==1&&emitted==3&&trace[3,"hex"]==trace[2,"hex"],"production retry preserves all wire bytes")
	check(aq[1,"fsn"]==2&&!wq["count"],"retry neither advances FSN nor spends scheduler service")
	acknowledge();check(!aq["count"]&&sctp_irx_take(peer,0,0,b)==2048,"retried message drains")
	for(i=1;i<=2048;i++)check(b[i]==i%256,"exact retried bytes")
	init(1);queue(0,1024,256);queue(1,1024,256)
	tx["window"]=0;tx["advertised"]=1
	check(app_pump()==0&&!emitted&&tx["next"]==10&&wq["count"]==2,"blocked allocation assigns no TSNs or service")
	channels[0,"policy"]=2;tx["m",1,"policy"]=2;tx["m",1,"value"]=1
	now=1;check(pr_send_expire(tx,now)==1,"unsent scheduled head expires")
	tx["window"]=tx["advertised"]=131072;drain()
	check(emitted==1&&trace[1,"sid"]==1&&channels[0,"mid",0]==0&&!wq["count"],"cancelled head consumes no MID, TSN or scheduling service")
	init(1);queue(0,1024,256);tx["m",1,"policy"]=2;tx["m",1,"value"]=1
	tx["window"]=0;tx["advertised"]=1;check(app_pump()==0&&wq["count"]==1,"last head waits for credit")
	now=1;check(pr_send_expire(tx,now)==1&&app_pump()==0&&!aq["count"]&&!wq["count"],"last scheduled expiry clears service state without a later enqueue")
	keys=0;for(key in schedule)keys++
	check(!keys&&tx["next"]==10,"cancelled final head leaves no scheduler metadata or assigned TSN")
	print "PASS: production immutable retry, blocked allocation and scheduled-message expiry ("checks" checks)"
}
