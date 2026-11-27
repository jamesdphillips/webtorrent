BEGIN{
	init(1);open_body(b,256);user(100,1,0,3,50,b,12);acknowledge()
	notice(1,"OPEN",1,0);consume(1)
	b[1]=0;user(101,1,0,6,53,b,1)
	e[1,"sid"]=1;e[1,"unordered"]=1;e[1,"mid"]=0
	n=sctp_iforward(p,5001,5000,101,102,e,1);deliver(p,n)
	check(!rx["used"]&&sctp_irx_next(rx,1,1)==1&&inbox["next"]==1,"production I-FORWARD drops incomplete message")
	b[1]=255;user(103,1,1,7,53,b,1)
	notice(2,"MESSAGE",1,1);consume(2)
	check(!inbox["count"]&&!rx["used"],"later unordered message delivers after skip")
	n=sctp_data(p,5001,5000,101,104,1,0,53,b,1);deliver(p,n)
	check(association["state"]=="CLOSED"&&out_type[emitted]==6,"DATA is a protocol violation in I-DATA mode")
	print "PASS: production I-DATA receipt, I-FORWARD, inbox delivery and mixed-mode rejection ("checks" checks)"
}
