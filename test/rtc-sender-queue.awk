BEGIN{
	init(1);queue(0,8192,128);queue(1,8192,1024)
	check(app_pump()==4&&app_pump()==4,"weighted pump batches")
	for(i=1;i<=8;i++)count[trace[i,"sid"]]++
	check(count[0]==1&&count[1]==7,"high priority shares service while low priority progresses")
	drain()
	for(sid=0;sid<2;sid++){
		check(sctp_irx_take(peer,sid,0,b)==8192&&b["mid"]==0,"interleaved message completes")
		for(i=1;i<=8192;i++)check(b[i]==(i+sid)%256,"exact production payload bytes")
	}
	keys=0;for(key in schedule)keys++
	check(!keys&&!wq["count"]&&!peer["used"],"scheduler metadata and receive storage retire")
	init(1);queue(0,2049,0);tx["window"]=tx["advertised"]=17
	check(app_pump()==1&&trace[1,"length"]==17,"flow credit determines first fragment size")
	acknowledge();drain()
	check(emitted==3&&trace[2,"fsn"]==1&&trace[3,"fsn"]==2&&trace[3,"length"]==1008,"FSNs count fragments independently of byte offsets")
	check(sctp_irx_take(peer,0,0,b)==2049,"variable fragment sizes reassemble")
	for(i=1;i<=2049;i++)check(b[i]==i%256,"exact variable-fragment bytes")
	init(0);queue(0,2049,256);drain()
	check(emitted==3&&sctp_rx_take(peer,0,b)==2049,"DATA fallback retains fragment layout")
	for(i=1;i<=2049;i++)check(b[i]==i%256,"exact fallback bytes")
	print "PASS: production weighted queue, I-DATA fragments, flow-limited FSNs, metadata retirement and DATA fallback ("checks" checks)"
}
