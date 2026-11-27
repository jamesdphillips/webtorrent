BEGIN{
	init(0);open_body(b,256)
	n=sctp_data(p,5001,5000,101,100,1,0,50,b,12);deliver(p,n);acknowledge()
	notice(1,"OPEN",1,0);consume(1)
	b[1]=255;n=sctp_user_packet(p,5001,5000,101,101,1,0,53,b,1,7,0);deliver(p,n)
	notice(2,"MESSAGE",1,1);consume(2)
	check(!inbox["count"]&&!rx["used"]&&rx["capacity"]==65536,"DATA fallback retains receive credit and delivery")
	e[1,"sid"]=1;e[1,"unordered"]=1;e[1,"mid"]=0
	n=sctp_iforward(p,5001,5000,101,102,e,1);deliver(p,n)
	check(association["state"]=="CLOSED"&&out_type[emitted]==6,"I-FORWARD is a protocol violation without interleaving")
	print "PASS: production DATA fallback, unordered receipt and I-FORWARD mode rejection ("checks" checks)"
}
