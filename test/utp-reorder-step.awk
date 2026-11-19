function check(ok,message){if(!ok){print "FAIL: " action ": " message > "/dev/stderr";exit 1}}
function write_packet(h,bytes,size,path,    count,i){
	count=utp_encode(h,bytes,size,encoded);check(count,"encode")
	printf "%s","" > path
	for(i=1;i<=count;i++)printf "%c",encoded[i] > path
	close(path)
}
function data_packet(type,size,base,path,override,    i){
	check(utp_header(s,h,type,now),"DATA header")
	if(override>=0)h["seq"]=override
	for(i=1;i<=size;i++)bytes[i]=(base+i-1)%256
	write_packet(h,bytes,size,path)
	if(override<0)utp_sent(s,type)
}
FILENAME==ARGV[1]{key=$2;gsub(/:/,SUBSEP,key);if($1=="s")s[key]=$3;else r[key]=$3;next}
{for(i=1;i<=NF;i++)packet[++n]=$i}
END{
	if(action=="init"){
		check(utp_init(c,65535,65535,2048) && utp_header(c,h,4,now),"client setup")
		check(utp_accept(a,h,65535,2048,now) && utp_header(a,h,2,now),"server setup")
		check(utp_control(c,h,now)==1,"establish test session")
		if(role=="client")for(key in c)s[key]=c[key];else for(key in a)s[key]=a[key]
		check(utp_rx_init(r,(s["ack"]+1)%65536,2048),"receive setup")
		if(role=="client"){
			data_packet(0,512,0,dir "/zero",-1)
			data_packet(0,512,127,dir "/one",-1)
			data_packet(1,3,254,dir "/fin",-1)
			data_packet(0,512,17,dir "/duplicate",1)
		}
	}else if(action=="drain"){
		check(utp_rx_take(r,bytes,7)==7,"first read")
		printf "%s","" > (dir "/received")
		for(i=1;i<=7;i++)printf "%c",bytes[i] > (dir "/received")
		check(utp_rx_take(r,bytes,65536)==1020,"remaining read")
		for(i=1;i<=1020;i++)printf "%c",bytes[i] > (dir "/received")
		close(dir "/received");check(utp_rx_take(r,bytes,1)==-1,"EOF after bytes")
		check(utp_rx_header(r,s,h,2,now),"window update");write_packet(h,bytes,0,dir "/send")
	}else{
		check(utp_decode(packet,n,h) && utp_control(s,h,now)==1,"bound packet control")
		if(role=="server"){
			check(utp_rx_put(r,h,packet,n)==(action=="duplicate"?2:1),"retain/duplicate result")
			check(r["ack"]==(action=="fill"?2:65535),"cumulative ACK")
			check(r["used"]==(action=="fill"?1027:(action=="fin-gap"?515:512)),"retained bytes")
			check(utp_rx_header(r,s,h,2,now),"ACK header");write_packet(h,bytes,0,dir "/send")
		}else{
			check(h["type"]==2 && h["seq"]==65535,"STATE sequence")
			if(action=="gap" || action=="duplicate" || action=="fin-gap"){
				check(h["ack"]==65535 && utp_sacked(h,packet,1),"gap ACK")
				check(utp_sacked(h,packet,2)==(action=="fin-gap"),"FIN receipt bit")
				check(h["window"]==(action=="fin-gap"?1533:1536),"retained window")
			}else check(h["ack"]==2 && !h["sack_len"] && h["window"]==(action=="fill"?1021:2048),"filled/reopened window")
		}
	}
	printf "%s","" > saved
	for(key in s){if(key=="phase")print "s",key,s[key] > saved;else printf "s %s %.0f\n",key,s[key] > saved}
	for(key in r){text=key;gsub(SUBSEP,":",text);printf "r %s %.0f\n",text,r[key] > saved}
	close(saved)
}
