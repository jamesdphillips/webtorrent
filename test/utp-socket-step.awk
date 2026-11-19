function check(ok,message){if(!ok){print "FAIL: " action ": " message > "/dev/stderr";exit 1}}
function emit(type,size,    i,count){
	check(utp_header(s,h,type,now),"header")
	for(i=1;i<=size;i++)data[i]=(role=="client"?(i-1)%256:255-(i-1)%256)
	count=utp_encode(h,data,size,out);check(count,"encode")
	for(i=1;i<=count;i++)printf "%c",out[i]
	utp_sent(s,type)
}
FILENAME==ARGV[1]{s[$1]=$2;next}
{for(i=1;i<=NF;i++)packet[++n]=$i}
END{
	if(action=="start"){
		check(utp_init(s,65535,65535,65536),"initialize");emit(4,0)
	}else if(action=="retry"){
		check(s["phase"]=="syn-sent" && s["next"]==0,"retry reserves no extra sequence");emit(4,0)
	}else if(action=="data")emit(0,1024)
	else{
		check(utp_decode(packet,n,h),"decode")
		if(action=="accept"){
			check(utp_accept(s,h,65535,65536,now),"accept");emit(2,0)
		}else if(action=="repeat"){
			check(utp_control(s,h,now)==2 && s["next"]==65535,"duplicate SYN");emit(2,0)
		}else{
			check(utp_control(s,h,now)==1,"control")
			if(action=="connect")check(s["phase"]=="connected" && s["ack"]==65534,"initial ACK")
			else if(action=="receive"){
				check(h["type"]==0 && h["size"]==1024,"DATA size")
				check(utp_received(s,h["seq"]),"ordered receive")
				printf "%s","" > sink
				for(i=h["body"];i<h["body"]+h["size"];i++)printf "%c",packet[i] > sink
				close(sink);emit(2,0)
			}else if(action=="ack"){
				check(h["type"]==2 && h["ack"]==(role=="client"?0:65535),"DATA acknowledgment")
				check(s["next"]==(role=="client"?1:0),"STATE preserves next sequence")
			}else check(0,"unknown action")
		}
	}
	printf "%s","" > saved
	for(key in s)if(key=="phase")print key,s[key] > saved;else printf "%s %.0f\n",key,s[key] > saved
	close(saved)
}
