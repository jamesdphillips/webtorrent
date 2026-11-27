BEGIN{
	first=4294967232
	check(sctp_irx_init(s,first,65535,4194304,1024,256),"full future-cache budget across TSN wrap")
	for(sid=0;sid<64;sid++)for(fsn=0;fsn<64;fsn++){
		t=(first+64+64*sid+fsn)%4294967296
		check(admit(s,t,sid,1,fsn,(fsn==0?2:(fsn==63?1:0)),1024,1024*fsn)==1,"cache complete future ordered messages")
	}
	check(s["used"]==4194304&&s["i-count"]==64&&s["cum"]==first-1,"future cache exactly fills byte budget")
	sack(s,first-1,0,65,4160)
	for(sid=0;sid<64;sid++){
		check(admit(s,(first+sid)%4294967296,sid,0,0,3,1,0)==1,"missing prefix reclaims space even at zero credit")
		check(sctp_irx_take(s,sid,0,b)==1&&b[1]==0&&b["mid"]==0,"prefix delivered before future message")
		if(sid==0)check(!(("seen",4095) in s)&&!(("len",4095) in s),"evicted tail loses its gap receipt atomically")
		if(sid<63)exact(s,sid,1)
		else check(!sctp_irx_take(s,sid,0,b),"revoked tail remains incomplete until retransmitted")
	}
	check(s["used"]==64512&&s["i-count"]==1&&s["cum"]==4094,"delivered gap receipts bridge every original missing prefix")
	check(admit(s,4095,63,1,63,1,1024,64512)==1,"revoked last fragment retransmits")
	exact(s,63,1)
	check(!s["used"]&&!s["i-count"]&&s["cum"]==4095,"reclaimed cache and retransmission fully drain")
	sack(s,4095,4194304,0,0)
	print "PASS: zero-credit prefix reclaim, full 4 MiB future cache, receipt revocation, TSN wrap and retransmission ("checks" checks)"
}
