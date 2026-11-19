BEGIN{
	setup(0,8)
	check(put(1,0,6,10)==1 && put(2,0,3,20)==0 && r["used"]==6,"bounded bytes and no SACK reneging")
	ack();check(utp_sacked(decoded,out,1) && !utp_sacked(decoded,out,2) && h["window"]==2,"only retained data acknowledged")
	check(put(0,0,2,0)==1 && r["ready"]==8,"remaining window fills missing prefix")
	ack();check(h["window"]==0 && h["ack"]==1,"full receive window")
	check(put(2,0,1,0)==0 && r["ack"]==1,"full buffer cannot accept or ACK more")
	check(utp_rx_take(r,out,8)==8 && out[1]==0 && out[2]==1 && out[3]==10 && out[8]==15,"buffer survived pressure")
	ack();check(h["window"]==8,"drain reopens window")
	setup(0,8)
	check(put(1024,0,1,0)==0 && put(1023,0,1,0)==1,"bounded sequence gap")
	ack();check(h["sack_len"]==128 && utp_sacked(decoded,out,1023),"largest supported SACK gap")
	setup(0,8)
	check(put(0,0,2,0)==1 && put(3,0,6,10)==1,"prefix plus later data")
	check(put(1,1,7,20)==0 && !("fin" in r) && r["used"]==8,"rejected FIN cannot discard data")
	ack();check(utp_sacked(decoded,out,3) && h["sack_len"]==4 && h["sack",1]==2,"rejected FIN cannot acknowledge absent packets")
	check(utp_rx_take(r,out,2)==2 && put(1,1,7,20)==1 && r["used"]==7,"accepted FIN prunes only data beyond EOF")
	check(utp_rx_take(r,out,8)==7 && out[1]==20 && out[7]==26,"retained FIN bytes")
	setup(100,65536)
	check(put(102,0,16384,102)==1 && put(101,0,16384,101)==1 && put(100,0,16384,100)==1,"large reverse-order packets")
	check(utp_rx_take(r,out,40000)==40000,"large partial drain")
	for(i=1;i<=40000;i++)check(out[i]==(100+int((i-1)/16384)+(i-1)%16384)%256,"large ordered byte " i)
	check(put(103,0,20000,103)==1 && r["tail"]==3616,"byte ring wraps")
	check(utp_rx_take(r,out,65536)==29152,"drain wrapped ring")
	for(i=1;i<=29152;i++){
		if(i<=9152)expected=(102+7232+i-1)%256;else expected=(103+i-9153)%256
		check(out[i]==expected,"wrapped byte " i)
	}
	check(r["used"]==0 && r["ready"]==0 && utp_rx_take(r,out,0)==-2,"empty ring and invalid read limit")
	check(!utp_rx_init(r,0,65537) && !utp_rx_init(r,-1,8),"initial bounds")
	print "PASS: uTP ordered bytes, gaps/SACKs, duplicates, bounded windows, ring wrap, FIN and EOF"
}
