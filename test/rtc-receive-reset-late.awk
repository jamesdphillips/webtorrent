BEGIN{
	init(1);open_body(b,256);user(100,1,0,3,50,b,12);acknowledge();consume(1)
	reset_request(100,101,3)
	check(reset["receive-pending"]&&!(("defer",3) in rx)&&!(3 in receive_streams),"reset names a stream not yet received")
	open_body(b,1024);user(101,3,0,3,50,b,12)
	notice(2,"OPEN",3,0)
	check(!reset["receive-pending"]&&channels[3,"in-reset"]&&rx["i-reset",3],"late old OPEN is drained and its reset marker is installed")
	check(sctp_irx_next(rx,1,0)==1&&!sctp_irx_next(rx,3,0),"unaffected stream retains its MID counter")
	acknowledge();check(reset["pending"],"opposite reset starts after old acknowledgement drains")
	consume(2);reset_response(reset["seq"]);notice(3,"CLOSE",3,0)
	check(!(3 in channels)&&!(("defer",3) in rx)&&channels[1]=="open","empty held generation releases without disturbing another channel")
	consume(3);open_body(b,512);user(102,3,0,3,50,b,12);acknowledge()
	notice(4,"OPEN",3,0);consume(4)
	check(channels[3]=="open"&&channels[3,"priority"]==512&&receive_stream_count==2&&!inbox["count"],"late stream reopens at MID zero with bounded accounting")
	print "PASS: production reset of a stream discovered after its request, empty generation and unaffected channel ("checks" checks)"
}
