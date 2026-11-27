BEGIN{
	check(sctp_irx_init(s,0,65535,4194304,1024,256),"reactor-sized prefix reserve")
	for(mid=1;mid<=768;mid++)check(receive(s,512+mid,0,mid,7,53,mid%256,1)==1&&sctp_irx_take(s,0,1,b)==1,"fill unreserved metadata with delivered future markers")
	check(s["i-count"]==768&&!s["used"]&&receive(s,1409,0,769,7,53,1,1)==0&&!(("seen",1409) in s),"future traffic cannot consume the 256-slot reserve")
	for(sid=0;sid<64;sid++){
		check(receive(s,2*sid,sid,0,2,53,sid,1)==1,"ordered prefix per active stream")
		check(receive(s,2*sid+1,sid,0,6,53,sid,1)==1,"unordered prefix per active stream")
	}
	for(sid=0;sid<64;sid++){
		check(sctp_rx_defer(s,sid,1280),"defer each stream")
		check(receive(s,1281+2*sid,sid,0,2,53,sid,1)==1,"held ordered prefix per stream")
		check(receive(s,1282+2*sid,sid,0,6,53,sid,1)==1,"held unordered prefix per stream")
	}
	check(s["i-count"]==1024&&s["used"]==256&&s["cum"]==127,"all four prefix contexts per stream fit exactly")
	check(receive(s,128,0,0,1,1,10,1)==1&&sctp_irx_take(s,0,0,b)==2&&b[1]==0&&b[2]==10,"existing ordered prefix completes at the metadata cap")
	check(receive(s,129,0,0,5,1,11,1)==1&&sctp_irx_take(s,0,1,b)==2&&b[1]==0&&b[2]==11,"existing unordered prefix completes at the metadata cap")
	check(s["i-count"]==254&&s["used"]==254&&sctp_irx_next(s,0,1)==769,"prefix completion retires 768 markers while retaining held generations")
	print "PASS: 64 streams, two MID spaces and two generations retain prefix capacity at 1024 message slots ("checks" checks)"
}
