# Persistent small channel reactor; independent of packet transport.
BEGIN{
	if(!length(local_tag))local_tag=16909060;if(!length(first_tsn))first_tsn=1
	if(!length(local_port))local_port=5000;if(!length(peer_port))peer_port=5000
}
function channel_emit(b,n,    i,size,file,line){
	if(n<1||n>4096)exit 1
	if(length(wire_queue)&&!wire_lost){
		file=wire_queue "/failed";wire_lost=((getline line <file)>=0);close(file)
		if(!wire_lost){
			file=wire_queue "/" ((wire_emitted+1)%64)
			wire_lost=((getline line<file)>=0);close(file)
			if(wire_lost)file=wire_queue "/failed"
			if(wire_lost)print 1>file
			else printf "%.0f %d\n",wire_emitted+1,n>file
			if(close(file))exit 1
		}
	}
	size=n
	for(i=0;i<4;i++){printf "%c",size%256>output;size=int(size/256)}
	for(i=1;i<=n;i++)printf "%c",b[i]>output
	emitted++;wire_emitted++
}
{
	printf "%s","">output
	now=$2+0
	if(now<clock||now!=int(now))exit 1
	clock=now
	if($1=="init"){
		if(started||NF!=2)exit 1
		if(!channel_begin())exit 1
	}else if($1=="packet"){
		if(!started||NF!=3||length($3)%2||length($3)>131070||$3!~/^[0-9a-f]+$/)exit 1
		for(i in packet)delete packet[i]
		n=length($3)/2
		for(i=1;i<=n;i++)packet[i]=hex_byte($3,i*2-1)
		frames++
		channel_receive(packet,n)
	}else if($1=="shutdown"){
		print (started&&rx_ready&&NF==2&&shutdown_open(association,now,tx["rto"])?"ACCEPTED":"REJECTED")>app_status;close(app_status)
	}else if($1=="transport"){
  accepted=started&&NF==3&&$3~/^[01]$/
  if(accepted){wire_emitted=wire_lost=0;dtls_client=$3+0}
  print (accepted?"ACCEPTED":"REJECTED")>app_status;close(app_status)
	}else if($1=="retire"||$1=="rebind"){
  print (($1=="retire"?NF==2&&channel_retire():NF==7&&channel_rebind_control($3,$4,$5,$6,$7))?"ACCEPTED":"REJECTED")>app_status;close(app_status)
 }else if($1=="open"||$1=="send"||$1=="consume"||$1=="close"||$1=="data-mtu"||$1~/^peer-limit(-ready)?$/||$1~/^pmtu-(path|wire|off)$/){
		print (app_command()?"ACCEPTED":"REJECTED")>app_status;close(app_status)
	}else if($1=="cookie-signed"||$1=="cookie-verified"||$1=="cookie-rejected"){
		if(NF!=($1=="cookie-rejected"?2:3)||!started)exit 1
		channel_cookie_result(substr($1,8),$3)
	}else if($1=="tick"){
		if(NF!=2||!started)exit 1
		action=assoc_tick(association,now)
		if(action<0)exit 1
		if(action>0)channel_emit(handshake,action)
		app_tick()
	}else exit 1
	app_pump()
	channel_shutdown_progress($1=="tick")
	app_report()
	close(output)
	print frames+0,emitted+0,rx["used"]+0,sent+0,sprintf("%.0f",tx["ack"]),tx["active"]+0,association["state"],sprintf("%.0f",peer_tag)>stats;close(stats)
	print "READY">ready;close(ready)
}
