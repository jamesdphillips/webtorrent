BEGIN{
	init(1)
	check(app_open(0,"-","-","unordered","")&&channels[0,"priority"]==256,"local OPEN uses normal priority")
	drain();check(sctp_irx_take(peer,0,0,b)==12&&b["ppid"]==50&&be_get(b,3,2)==256,"DCEP OPEN is ordered MID zero with advertised priority")
	for(key in b)delete b[key];b[1]=2;b["ppid"]=50
	check(app_message(b,1,0)&&channels[0]=="open","DCEP ACK opens unordered channel")
	check(app_send(0,53,"00ff")&&app_send(0,53,"0d"),"unordered application messages")
	drain();check(trace[2,"mid"]==0&&trace[3,"mid"]==1&&trace[2,"flags"]==7,"unordered MID space starts independently of DCEP")
	check(sctp_irx_take(peer,0,1,b)==1&&b[1]==13&&sctp_irx_take(peer,0,1,b)==2&&b[1]==0&&b[2]==255,"unordered binary messages retain boundaries")
	channels[0,"unordered"]=0;channels[0,"mid",0]=4294967295;peer["i-next",0,0]=4294967295
	check(app_send(0,53,"01")&&app_send(0,53,"02"),"ordered MID wrap queue")
	drain();check(trace[4,"mid"]==4294967295&&trace[5,"mid"]==0&&channels[0,"mid",0]==1,"production ordered MID wraps")
	check(sctp_irx_take(peer,0,0,b)==1&&b[1]==1&&sctp_irx_take(peer,0,0,b)==1&&b[1]==2,"ordered wrap delivers in order")
	for(i=1;i<=12;i++)b[i]=0;b[1]=3;be_put(b,3,1024,2);b["ppid"]=50;b["unordered"]=0
	check(app_message(b,12,1)&&channels[1,"priority"]==1024,"remote DCEP priority reaches scheduler weight")
	drain();check(trace[6,"sid"]==1&&trace[6,"mid"]==0&&trace[6,"flags"]==3,"remote OPEN acknowledgement uses its own ordered MID zero")
	channels[0,"in-reset"]=channels[0,"out-reset"]=1
	check(app_reset_closed()&&!((0,"priority") in channels)&&!((0,"mid",0) in channels)&&!((0,"mid",1) in channels),"closed stream forgets priority and both MID counters")
	print "PASS: production DCEP priorities, control MIDs, ordered/unordered counters and wrap ("checks" checks)"
}
