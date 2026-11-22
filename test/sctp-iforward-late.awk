BEGIN{
	check(sctp_irx_init(s,1,2,16,8),"stranded floor with late data init");s["pr"]=1
	check(receive(s,3,0,1,3,53,1,1)==1&&forward(s,1,0,0,2)==1,"complete MID keeps skipped floor pending")
	check(sctp_irx_next(s,0,0)==1&&receive(s,2,0,2,3,53,2,1)==1&&s["cum"]==3&&s["used"]==1,"late skipped future MID cannot reopen while stranded data waits")
	check(sctp_irx_forward_take(s,0,0,b)==1&&b["mid"]==1&&sctp_irx_next(s,0,0)==3&&!s["i-count"],"stranded floor retires once")
	check(sctp_irx_init(s,1,1,16,8),"two order spaces init");s["pr"]=1
	check(receive(s,2,0,1,3,53,1,1)==1&&receive(s,3,0,1,7,53,2,1)==1,"complete ordered and unordered messages")
	e[1,"sid"]=0;e[1,"unordered"]=0;e[1,"mid"]=2
	e[2,"sid"]=0;e[2,"unordered"]=1;e[2,"mid"]=3
	n=sctp_iforward(p,5000,5000,1,1,e,2)
	check(sctp_irx_forward(s,p,n,13)==1&&s["cum"]==3,"separate ordered/unordered entries")
	check(sctp_irx_forward_take(s,0,0,b)==1&&sctp_irx_next(s,0,0)==3,"ordered floor")
	check(sctp_irx_forward_take(s,0,1,b)==1&&sctp_irx_next(s,0,1)==4&&!s["i-count"],"unordered floor")
	check(sctp_irx_init(s,4294967295,1,16,4),"TSN zero fragment init");s["pr"]=1
	check(receive(s,0,0,0,1,1,255,1)==1,"stored TSN zero")
	check(forward(s,4294967295,0,0,0)==1&&s["cum"]==0&&!s["used"]&&!s["i-count"],"TSN zero is a valid fragment-list node")
	check(sctp_irx_init(s,0,1,4,4),"discard without credit init");s["pr"]=1
	check(forward(s,0,0,0,0)==1&&receive(s,1,0,0,3,53,0,8)==1&&!s["used"]&&!s["i-count"],"abandoned payload larger than available credit is not buffered")
	check(sctp_irx_init(s,0,1,16,4),"obsolete floor init");s["pr"]=1
	check(forward(s,0,0,0,0)==1,"initial skip floor")
	s["i-next",0,0]=2147483647
	for(mid=2147483647;mid<=2147483649;mid++){
		check(receive(s,mid-2147483646,0,mid,3,53,65,1)==1&&s["used"]==1,"legitimate MID after long progress")
		check(sctp_irx_forward_take(s,0,0,b)==1&&b["mid"]==mid,"old abandonment floor cannot shadow a new MID cycle")
	}
	check(!(("i-abandoned",0,0) in s),"expire obsolete half-space skip marker")
	print "I-FORWARD final receive assertions:",checks
}
