BEGIN{
	check(sctp_irx_init(s,0,2,16,8),"old forward init");s["pr"]=1
	check(receive(s,0,0,0,2,53,1,1)==1&&sctp_rx_defer(s,0,1),"old partial and cutoff")
	check(receive(s,2,0,0,2,53,2,1)==1&&receive(s,3,0,0,1,1,3,1)==1,"held complete message uses same MID")
	check(forward(s,1,0,0,0)==1&&s["used"]==2&&s["cum"]==3,"old skip cannot abandon held generation")
	check(sctp_irx_reset(s,0)==1&&sctp_irx_release(s,0)==2,"old skip floor resets before release")
	check(sctp_irx_forward_take(s,0,0,b)==2&&b[1]==2&&b[2]==3,"new message survives old FORWARD")
	save(s);check(forward(s,1,0,0,2147483648)==2&&same(s),"stale old-generation skip ignores now-ambiguous MID")
	check(sctp_irx_init(s,10,2,16,8),"new forward init");s["pr"]=1
	check(sctp_rx_defer(s,0,9)&&sctp_irx_reset(s,0)==1,"empty old generation resets")
	check(receive(s,10,0,0,2,53,9,1)==1&&receive(s,12,0,0,6,53,10,1)==1,"new ordered/unordered partials remain held")
	check(receive(s,14,0,1,3,53,11,1)==1&&receive(s,15,1,0,2,53,12,1)==1,"stranded new complete message and other stream")
	e[1,"sid"]=e[2,"sid"]=0;e[1,"unordered"]=0;e[2,"unordered"]=1;e[1,"mid"]=e[2,"mid"]=0
	n=sctp_iforward(p,5000,5000,1,13,e,2)
	check(sctp_valid(p,n,1)&&sctp_irx_forward(s,p,n,13)==1&&s["used"]==2,"post-reset skip refunds held partials only")
	check(receive(s,11,0,0,1,1,13,1)==2&&s["used"]==2&&s["cum"]==15,"late skipped held fragment receives without buffering")
	check(sctp_irx_release(s,0)==1&&sctp_irx_next(s,0,1)==1,"release preserves new-generation skip floors")
	check(sctp_irx_forward_take(s,0,0,b)==1&&b[1]==11&&b["mid"]==1&&sctp_irx_next(s,0,0)==2,"complete stranded message delivers after release")
	check(receive(s,16,1,0,1,1,14,1)==1&&sctp_irx_take(s,1,0,b)==2&&b[1]==12&&b[2]==14&&!s["used"],"other stream survives reset and skip")
	print "PASS: generation-aware I-FORWARD, stale skips, held partial abandonment and stranded delivery ("checks" checks)"
}
