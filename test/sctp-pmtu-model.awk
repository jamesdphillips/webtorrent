BEGIN{
	split("480 512 1024 1196 1200 1276 1400 1500 1700 2048 4092 4096 4200",limits," ")
	seed=19;tx["errors"]=7
	for(path=1;path<=13;path++)for(pattern=0;pattern<4;pattern++){
		check(sctp_pmtu_init(s,512,1200,4096,0,0),"model init")
		t=0;last=0;epochs=0
		for(step=0;step<32;step++){
			if(step==12){
				check(sctp_pmtu_path(s,256,1024,2048,++epochs,t),"model migration")
				check(s["serial"]==last&&!s["mtu-wire"],"migration invalidates size, not nonce history")
			}
			size=sctp_pmtu_tick(s,t)
			check(size>=0&&s["tries"]<=3,"bounded loss counter")
			if(!size)break
			id=begin(size);check(id>last,"fresh attempt");last=id
			check(sctp_pmtu_wire(s,epochs,id,size+65,1,t+1),"actual packet report")
			seed=(seed*48271)%2147483647
			if(size<=limits[path]&&(pattern==0||seed%(7+pattern))){
				check(sctp_pmtu_ack(s,epochs,id,t+2),"delivered probe acknowledged");t+=2
				check(s["mtu"]==size&&s["mtu-wire"]==size+65,"only acknowledged size learned")
				save(s);check(!sctp_pmtu_ack(s,epochs,id,t)&&same(s),"duplicate cannot advance")
			}else{
				save(s);check(s["mtu-wire"]==0||s["mtu"]<=limits[path],"emission alone cannot raise budget")
				t+=16000
			}
			check(!s["mtu-wire"]||s["mtu"]<=limits[path],"learned budget never exceeds delivered capacity")
			check(tx["errors"]==7,"probe loss cannot charge association failures")
		}
	}
	print "PASS: PMTU simulated capacities, loss patterns, path changes and separate association counters (" tests " checks)"
}
