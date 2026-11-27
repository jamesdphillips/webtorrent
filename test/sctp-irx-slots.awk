BEGIN{
	check(sctp_irx_init(s,0,2,16,4,2),"reserve both streams' prefixes")
	for(mid=1;mid<=2;mid++)check(receive(s,mid+1,0,mid,7,53,mid,1)==1&&sctp_irx_take(s,0,1,b)==1,"delivered future MID retains a marker")
	check(receive(s,4,0,3,7,53,3,1)==0&&!(("seen",4) in s)&&!s["used"]&&s["i-count"]==2,"future admission stops before prefix reserve")
	check(receive(s,1,1,0,2,53,9,1)==1&&s["i-count"]==3,"other stream can occupy its prefix slot")
	check(receive(s,0,0,0,7,53,0,1)==1&&s["cum"]==3&&s["i-count"]==4,"oldest missing prefix still fits at full metadata capacity")
	check(sctp_irx_take(s,0,1,b)==1&&b[1]==0&&s["i-count"]==1&&sctp_irx_next(s,0,1)==3,"missing prefix retires all contiguous markers")
	check(receive(s,4,0,3,7,53,3,1)==1&&sctp_irx_take(s,0,1,b)==1&&b[1]==3,"refused future message retransmits after prefix progress")
	sack(s,4,15,0,0)
	check(receive(s,5,1,0,1,1,10,1)==1&&sctp_irx_take(s,1,0,b)==2&&b[1]==9&&b[2]==10,"other stream's incomplete message can finish")
	sack(s,5,16,0,0)
	check(!s["i-count"]&&!s["used"]&&s["i-reserve"]==2,"all payload and metadata drain")
	check(!sctp_irx_init(s,0,2,16,4,0)&&!sctp_irx_init(s,0,2,16,4,5)&&!sctp_irx_init(s,0,2,16,4,1.5),"invalid reserve bounds")
	check(s["cum"]==5&&s["i-reserve"]==2&&s["capacity"]==16,"invalid initialization preserves prior state")
	check(sctp_irx_init(s,0,2,16,4)&&s["i-reserve"]==1,"existing callers retain the one-slot default")
	print "PASS: multi-stream prefix reservations, no receipt on refusal, retransmission, credit and reserve bounds ("checks" checks)"
}
