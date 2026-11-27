BEGIN{
	check(sctp_irx_init(s,0,64,4194304,128),"bounded multi-stream budget")
	sack(s,4294967295,4194304,0,0)
	check(!sctp_irx_init(s,0,64,4194305,128)&&s["capacity"]==4194304,"budget overflow preserves state")
	check(!sctp_irx_init(s,0,64,1.5,128)&&s["capacity"]==4194304,"fractional budget preserves state")
	check(!sctp_rx_init(old,0,64,131072),"DATA retains its existing budget limit")
	# Two 64 KiB messages overlap; neither can deliver at the old window size.
	check(sctp_irx_init(s,0,2,131072,4),"two full messages fit")
	for(fsn=0;fsn<64;fsn++)for(sid=0;sid<2;sid++){
		flags=(fsn==0?2:(fsn==63?1:0));value=(fsn==0?53:fsn)
		check(receive(s,2*fsn+sid,sid,0,flags,value,fsn+sid,1024)==1,"interleaved admission")
	}
	check(s["used"]==131072&&s["cum"]==127,"both full payloads acknowledged")
	sack(s,127,0,0,0)
	check(receive(s,128,0,0,0,64,99,1)==-1&&s["cum"]==127&&s["used"]==131072,"oversized MID refused atomically")
	for(sid=0;sid<2;sid++){
		check(sctp_irx_take(s,sid,0,b)==65536,"full message delivery")
		for(i=1;i<=65536;i++)check(b[i]==int((i-1)/1024)+sid,"exact interleaved bytes")
		sack(s,127,65536*(sid+1),0,0)
	}
	check(!s["i-count"]&&!s["used"],"all message storage released")
	# An incomplete message cannot consume a second message's allowance.
	check(sctp_irx_init(s,0,2,131072,4),"per-message bound init")
	for(fsn=0;fsn<64;fsn++)check(receive(s,fsn,0,0,fsn?0:2,fsn?fsn:53,7,1024)==1,"bounded unfinished message")
	check(receive(s,64,0,0,1,64,8,1)==-1&&s["cum"]==63&&s["used"]==65536,"unfinished message exceeds 64 KiB without ACK")
	check(receive(s,64,1,0,3,53,9,1)==1&&sctp_irx_take(s,1,0,b)==1&&b[1]==9,"another stream retains capacity")
	print "I-DATA budget checks:",checks
}
