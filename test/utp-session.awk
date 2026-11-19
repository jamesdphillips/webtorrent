function check(ok,label){if(!ok){print "FAIL: " label > "/dev/stderr";exit 1}}
function transfer(from,to,type,now){
	check(utp_header(from,h,type,now),"build header")
	n=utp_encode(h,data,(type==0?1:0),packet)
	check(n && utp_decode(packet,n,got),"wire roundtrip")
	utp_sent(from,type)
	return utp_control(to,got,now+10)
}
BEGIN{
	data[1]=255
	check(utp_init(client,65535,65535,65536),"client initialization")
	check(utp_header(client,h,4,4294967290),"SYN header")
	check(h["id"]==65535 && h["seq"]==65535 && client["next"]==0,"SYN IDs and consumption")
	check(utp_header(client,h,3,4294967290) && h["id"]==0,"RESET during connect")
	check(utp_header(client,h,4,4294967290),"restore SYN")
	n=utp_encode(h,data,0,packet);check(utp_decode(packet,n,got),"decode SYN")
	check(utp_accept(server,got,65535,65536,4294967300),"accept SYN")
	check(server["send"]==65535 && server["recv"]==0 && server["next"]==65535 && server["reply"]==10,"accept IDs and timestamp wrap")
	check(utp_control(server,got,4294967310)==2 && server["ack"]==65535,"duplicate SYN")
	check(transfer(server,client,2,4294967320)==1,"SYN acknowledgment")
	check(client["phase"]=="connected" && client["ack"]==65534 && server["next"]==65535,"STATE consumes no sequence")
	check(transfer(client,server,0,4294967340)==1 && server["phase"]=="connected","client DATA")
	check(got["id"]==0 && got["seq"]==0 && got["ack"]==65534,"first DATA fields")
	check(utp_received(server,0),"commit client DATA after wrap")
	check(!utp_received(server,0) && !utp_received(server,2) && server["ack"]==0,"duplicate/gap cannot advance ACK")
	check(transfer(server,client,0,4294967360)==1 && got["seq"]==65535,"server first DATA matches STATE sequence")
	check(utp_received(client,65535) && server["next"]==0,"server DATA wrap")
	check(transfer(client,server,2,4294967380)==1 && client["next"]==1,"STATE does not consume DATA number")
	check(transfer(server,client,0,4294967400)==1 && got["seq"]==0 && utp_received(client,0),"second server DATA")
	check(utp_header(server,h,2,4294967420),"ACK header")
	h["seq"]=65535
	check(utp_control(client,h,4294967430)==1 && client["ack"]==0,"duplicate STATE cannot rewind receive ACK")
	h["ack"]=client["next"];h["window"]=7;h["time"]=0
	old=client["peer_window"];reply=client["reply"]
	check(!utp_control(client,h,4294967430) && client["peer_window"]==old && client["reply"]==reply,"future ACK rejected before mutation")
	h["ack"]=0;h["id"]=42
	check(!utp_control(client,h,4294967430),"wrong connection ID")
	h["type"]=4;h["id"]=server["send"];h["seq"]=server["syn"]
	check(!utp_control(server,h,4294967430) && server["ack"]==0,"old SYN cannot rewind connected state")
	h["type"]=3;h["id"]=42
	check(!utp_control(client,h,4294967430),"unknown RESET ID")
	h["id"]=client["send"];check(utp_control(client,h,4294967430)==-1,"RESET send ID")
	h["id"]=server["recv"];check(utp_control(server,h,4294967430)==-1,"RESET receive ID")
	check(!utp_header(client,h,0,4294967440),"reset connection cannot emit DATA")
	check(!utp_init(client,65536,0,1) && !utp_init(client,1,-1,1),"initial bounds")
	print "PASS: uTP connection IDs, non-consuming STATE, initial ACK, duplicates, wrap, reset, future-ACK rejection"
}
