BEGIN{
	check(sctp_irx_init(s,0,2,4,4)&&sctp_rx_defer(s,0,1),"held eviction init")
	check(receive(s,3,0,0,2,53,2,2)==1&&receive(s,4,0,0,1,1,4,2)==1,"held generation fills cache")
	check(receive(s,0,0,0,2,53,1,2)==1&&receive(s,1,0,0,1,1,3,1)==1,"old prefix evicts held fragments atomically")
	check(!(("held",3) in s)&&!(("held",4) in s)&&s["i-count"]==1,"held payload and indexes retire on eviction")
	check(sctp_irx_take(s,0,0,b)==3&&b[1]==1&&b[3]==3&&sctp_irx_reset(s,0)==1,"old generation drains after eviction")
	check(receive(s,3,0,0,2,53,2,2)==1&&receive(s,4,0,0,1,1,4,2)==1&&sctp_irx_release(s,0)==2,"revoked held fragments retransmit in same generation")
	check(sctp_irx_take(s,0,0,b)==4&&b[1]==2&&b[4]==4,"retransmitted new payload is exact")
	sack(s,1,4,2,3)
	check(receive(s,2,1,0,3,53,9,1)==1&&s["cum"]==4,"delivered held receipts bridge later gap")
	check(sctp_irx_init(s,0,1,8,4),"generation reuse init")
	for(cycle=0;cycle<64;cycle++){
		t=2*cycle
		check(receive(s,t,0,0,3,53,cycle,1)==1&&sctp_irx_take(s,0,0,b)==1&&b[1]==cycle,"old MID zero reused")
		check(sctp_rx_defer(s,0,t)&&receive(s,t+1,0,0,7,53,cycle+1,1)==1,"new unordered MID zero held")
		check(sctp_irx_reset(s,0)==1&&!sctp_irx_take(s,0,1,b)&&sctp_irx_release(s,0)==1,"alternating generation publishes once")
		check(sctp_irx_take(s,0,1,b)==1&&b[1]==cycle+1&&!s["used"]&&!s["i-count"],"reused generation delivers exact byte")
	}
	keys=0;for(key in s)keys++
	check(keys<45&&!s["used"]&&!s["i-count"]&&s["cum"]==127,"reset metadata stays bounded across repeated generation reuse")
	check(sctp_irx_init(s,0,1,8,4)&&sctp_rx_defer(s,0,4294967295)&&sctp_irx_reset(s,0)==1&&sctp_irx_release(s,0)==0,"empty reset publishes a fresh generation")
	check(receive(s,0,0,0,3,53,255,1)==1&&sctp_irx_take(s,0,0,b)==1&&b[1]==255,"first message after empty reset")
	check(sctp_rx_defer(s,0,0)&&sctp_irx_reset(s,0)==1&&sctp_irx_release(s,0)==0,"empty reset toggles back without stale indexes")
	check(receive(s,1,0,0,3,53,0,1)==1&&sctp_irx_take(s,0,0,b)==1&&b[1]==0,"MID zero after second empty reset")
	print "PASS: held-fragment eviction, retransmission, retained receipts and bounded repeated resets ("checks" checks)"
}
