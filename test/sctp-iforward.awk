BEGIN{
	check(sctp_irx_init(s,10,4,32,8),"forward init");s["pr"]=1
	check(receive(s,10,0,0,2,53,1,2)==1,"partial abandoned beginning")
	check(receive(s,12,0,0,1,2,2,2)==1,"stranded tail with missing FSN")
	check(receive(s,13,0,1,3,53,3,1)==1,"next message after abandoned prefix")
	check(forward(s,11,0,0,0)==1&&s["cum"]==13&&s["used"]==1,"skip closes gaps and refunds partial bytes")
	sack(s,13,31,0,0)
	check(sctp_irx_forward_take(s,0,0,b)==1&&b["mid"]==1&&b[1]==3&&!s["used"],"later ordered message progresses")
	check(receive(s,14,0,0,1,1,9,1)==1&&s["cum"]==14&&!s["used"]&&!s["i-count"],"late abandoned MID after cumulative point is received without buffering")
	sack(s,14,32,0,0)
	check(sctp_irx_init(s,10,4,32,8),"complete stranded init");s["pr"]=1
	check(receive(s,11,0,1,3,53,1,1)==1&&receive(s,12,0,3,3,53,3,1)==1,"complete messages before skip floor")
	check(forward(s,10,0,0,4)==1&&sctp_irx_next(s,0,0)==1,"retain first complete stranded message")
	check(forward(s,13,-1,0,0)==1,"new forward without repeated entry")
	check(sctp_irx_forward_take(s,0,0,b)==1&&b["mid"]==1&&sctp_irx_next(s,0,0)==3,"preserve pending floor after first delivery")
	check(sctp_irx_forward_take(s,0,0,b)==1&&b["mid"]==3&&sctp_irx_next(s,0,0)==5&&!(("i-skip",0,0) in s),"retire floor after stranded messages")
	check(sctp_irx_init(s,1,4,32,8),"other stream init");s["pr"]=1
	check(receive(s,1,0,0,2,53,1,1)==1,"live partial message before another stream abandons")
	check(forward(s,2,1,0,0)==1&&s["used"]==1,"do not infer missing FSNs from TSN adjacency")
	check(receive(s,3,0,0,1,1,2,1)==1&&sctp_irx_forward_take(s,0,0,b)==2&&b[1]==1&&b[2]==2,"live interleaved partial completes")
	check(sctp_irx_init(s,1,4,32,8),"unordered floor init");s["pr"]=1
	check(receive(s,2,0,1,7,53,1,1)==1&&receive(s,3,0,3,7,53,3,1)==1,"unordered complete stranded messages")
	check(forward(s,1,0,1,4)==1,"unordered skip")
	check(sctp_irx_forward_take(s,0,1,b)==1&&sctp_irx_forward_take(s,0,1,b)==1&&!s["i-count"]&&sctp_irx_next(s,0,1)==5,"out-of-order stranded delivery retires markers")
	check(sctp_irx_next(s,0,0)==0,"unordered skip preserves ordered counter")
	check(receive(s,4,0,2,7,53,2,1)==1&&!s["used"]&&!s["i-count"],"late unordered skipped MID is discarded")
	print "I-FORWARD receive assertions:",checks
}
