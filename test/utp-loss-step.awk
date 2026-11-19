function check(ok,label){if(!ok){print "FAIL: " action ": " label > "/dev/stderr";exit 1}}
function store(type,size,    seq,i,path){
	seq=utp_tx_queue(t,type,size);check(seq>=0,"queue")
	path=dir "/payload-" seq;printf "%s","" > path
	for(i=0;i<size;i++)print (seq*37+i)%256 > path
	close(path)
}
function write_packet(h,bytes,size,    n,i){
	n=utp_encode(h,bytes,size,encoded);check(n,"encode")
	for(i=1;i<=n;i++)printf "%c",encoded[i] > (dir "/send")
	close(dir "/send")
}
function save(a,prefix,    key,text){
	for(key in a){
		text=key;gsub(SUBSEP,":",text)
		if(key=="phase" || key=="stage")print prefix,text,a[key] > saved
		else printf "%s %s %.17g\n",prefix,text,a[key] > saved
	}
}
FILENAME==ARGV[1]{
	key=$2;gsub(/:/,SUBSEP,key)
	if($1=="s")s[key]=$3;else if($1=="r")r[key]=$3;else if($1=="g")g[key]=$3;else t[key]=$3
	next
}
{for(i=1;i<=NF;i++)packet[++n]=$i}
END{
	printf "%s","" > (dir "/send");close(dir "/send")
	if(action=="init"){
		check(utp_init(c,65535,65535,1024) && utp_header(c,h,4,now*1000),"client setup")
		check(utp_accept(a,h,65535,1024,now*1000) && utp_header(a,h,2,now*1000),"server setup")
		check(utp_control(c,h,now*1000)==1,"test handshake")
		if(role=="client"){
			for(key in c)s[key]=c[key]
			check(utp_tx_init(t,0,1024,1024,now),"sender init")
			if(congestion=="yes")check(utp_cc_init(g,150,1024,now),"controller init")
			t["stage"]="initial";for(i=0;i<4;i++)store(0,64)
		}else{
			for(key in a)s[key]=a[key]
			check(utp_rx_init(r,0,1024),"receiver init")
		}
	}else if(action=="poll"){
		deadline=(("due",4) in t?t["due",4]:0)
		budget=(congestion=="yes"?utp_cc_window(g,t["flight"],now):256)
		seq=utp_tx_poll(t,now,budget);check(seq!=-2,"sender poll")
		if(seq>=0){
			if(congestion=="yes"){
				before=g["window"]
				if(t["loss"]){
					check(utp_cc_loss(g,t["timeout"],now),"loss feedback")
					check(t["timeout"]?g["window"]==150:g["window"]<before,"loss window reduction")
					print g["window"] > (dir (t["timeout"]?"/cc-timeout":"/cc-fast"))
				}
				check(utp_cc_sent(g,t["len",seq],now,(t["srtt"]?t["srtt"]:100)),"send pacing feedback")
			}
			check(utp_header(s,h,t["type",seq],now*1000),"send header");h["seq"]=seq
			size=0;path=dir "/payload-" seq
			while((getline byte < path)>0)bytes[++size]=byte+0
			close(path);check(size==t["len",seq],"retained payload length")
			write_packet(h,bytes,size)
			if(!t["tries",seq])s["next"]=(seq+1)%65536
			print seq > (dir "/send-id");close(dir "/send-id")
			if(seq==4 && !t["tries",seq]){printf "%.17g\n",now > (dir "/sent4");close(dir "/sent4")}
			if(t["loss"]){
				if(t["timeout"]){
					check(seq==4 && now>=deadline,"timeout deadline")
					getline start < (dir "/sent4");close(dir "/sent4")
					printf "%d %.17g %.17g %.17g\n",seq,start,deadline,now > (dir "/timeout")
				}else{check(seq==0,"fast retry sequence");print seq > (dir "/fast")}
			}
		}
	}else{
		check(utp_decode(packet,n,h) && utp_control(s,h,now*1000)==1,"bound control packet")
		if(role=="client"){
			limited=(congestion=="yes" && t["used"]>=g["window"] && g["window"]<=t["window"])
			check(h["type"]==2 && utp_tx_ack(t,h,packet,now),"ACK processing")
			if(congestion=="yes")check(utp_cc_ack(g,h["delay"],t["acked"],limited,now),"delay/ACK feedback")
			if(!t["count"]){
				if(t["stage"]=="initial"){store(0,64);t["stage"]="tail"}
				else if(t["stage"]=="tail"){store(1,0);t["stage"]="fin"}
				else{printf "done\n" > (dir "/done");close(dir "/done")}
			}
		}else{
			check(utp_rx_put(r,h,packet,n)>0,"receive")
			if(r["eof"]){
				check(utp_rx_take(r,bytes,1024)==320,"complete retained stream")
				for(i=1;i<=320;i++)printf "%c",bytes[i] > (dir "/received")
				close(dir "/received");check(utp_rx_take(r,bytes,1)==-1,"EOF")
				print "done" > (dir "/done");close(dir "/done")
			}
			check(utp_rx_header(r,s,h,2,now*1000),"reply header");write_packet(h,bytes,0)
		}
	}
	printf "%s","" > saved;save(s,"s");save(t,"t");save(r,"r");save(g,"g");close(saved)
}
