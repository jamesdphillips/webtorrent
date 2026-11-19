FILENAME==ARGV[1]{
	key=$2;gsub(/:/,SUBSEP,key)
	if($1=="s")s[key]=$3;else if($1=="t")t[key]=$3;else if($1=="r")r[key]=$3;else g[key]=$3
	next
}
{for(i=1;i<=NF;i++)p[++n]=$i}
END{
	printf "%s","" > (dir "/send");close(dir "/send")
	printf "%s","" > (dir "/release");close(dir "/release")
	printf "%s","" > (dir "/queued");close(dir "/queued")
	if(action=="start"){
		s["active"]=now
		if(role=="listen")s["phase"]="listen"
		else{
			us_check(utp_init(s,id,first,65536) && utp_tx_init(t,first,65536,65536,now),"start")
			us_check(utp_tx_queue(t,4,0)==first && utp_cc_init(g,1000,65536,now),"SYN queue")
			s["active"]=now
		}
	}else if(action=="accept"){
		if(utp_decode(p,n,h) && h["type"]==4){
			us_check(utp_accept(s,h,first,65536,receipt),"accept")
			us_check(utp_tx_init(t,first,65536,h["window"],now) && utp_rx_init(r,(h["seq"]+1)%65536,65536) && utp_cc_init(g,1000,65536,now),"accept buffers")
			s["active"]=now;us_emit(2,-1,v,0)
		}
	}else if(action=="packet"){
		if(utp_decode(p,n,h)){
			control=utp_control(s,h,receipt);us_check(control!=-1,"peer reset")
			if(control){
				s["active"]=now
				if(control==2)us_emit(2,-1,v,0)
				else{
					if(!r["capacity"])us_check(utp_rx_init(r,(s["ack"]+1)%65536,65536),"receive buffer")
					us_ack()
					if(h["type"]==0 || h["type"]==1){
						us_check(utp_rx_put(r,h,p,n)>=0,"receive payload")
						us_emit(2,-1,v,0)
					}
				}
			}
		}
	}else if(action=="queue")us_queue()
	else if(action=="poll")us_poll()
	else if(action=="finish"){
		if(r["capacity"] && !("fin" in t))utp_tx_queue(t,1,0)
	}else if(action=="drain")us_drain()
	else if(action=="tick"){
		credit=t["window"];t["window"]=us_credit()
		if(have_input)us_queue()
		if(want_finish && r["capacity"] && !("fin" in t))utp_tx_queue(t,1,0)
		if(can_drain)us_drain()
		us_poll()
		t["window"]=credit
	}
	printf "%s","" > saved;us_save(s,"s");us_save(t,"t");us_save(r,"r");us_save(g,"g");close(saved)
	printf "%s %d %d %d %d %.0f %.0f\n",s["phase"],t["count"],(("fin" in t)?1:0),r["eof"],r["ready"],s["active"],int(t["rto"]+0.999999) > (dir "/status")
	close(dir "/status")
}
