function check(ok,message){if(!ok){print "FAIL: " message > "/dev/stderr";exit 1}}
function setup(first,capacity){
	check(utp_rx_init(r,first,capacity),"initialize receiver")
	check(utp_init(s,7,42,capacity),"initialize session");s["phase"]="connected"
}
function put(seq,type,len,base,    i,n){
	h["type"]=type;h["seq"]=seq;h["id"]=7;h["ack"]=0;h["time"]=0;h["delay"]=0;h["window"]=65536;h["sack_len"]=0
	for(i=1;i<=len;i++)data[i]=(base+i-1)%256
	n=utp_encode(h,data,len,p);check(n && utp_decode(p,n,h),"generate wire packet")
	return utp_rx_put(r,h,p,n)
}
function ack(    n){
	check(utp_rx_header(r,s,h,2,1000),"build receive ACK")
	n=utp_encode(h,data,0,out);check(n && utp_decode(out,n,decoded),"decode receive ACK")
}
BEGIN{
	setup(65535,16)
	check(put(0,0,2,255)==1 && r["ack"]==65534 && r["ready"]==0 && r["used"]==2,"retain wrapped gap")
	ack();check(h["window"]==14 && h["sack_len"]==4 && utp_sacked(decoded,out,0),"gap SACK and window")
	check(put(0,0,2,17)==2 && r["used"]==2,"duplicate cannot replace retained bytes")
	check(put(65535,0,3,0)==1 && r["ack"]==0 && r["ready"]==5,"fill gap before wrapped packet")
	check(utp_rx_take(r,out,2)==2 && out[1]==0 && out[2]==1 && !(3 in out),"partial read clears old output")
	ack();check(h["window"]==13 && h["sack_len"]==0,"reading restores credit without advancing ACK")
	check(put(1,0,1,13)==1,"append after partial read")
	check(utp_rx_take(r,out,8)==4 && out[1]==2 && out[2]==255 && out[3]==0 && out[4]==13,"deliver ordered bytes exactly once")
	check(utp_rx_take(r,out,8)==0 && r["used"]==0,"no duplicate delivery")
	check(put(3,1,0,0)==1 && !r["eof"] && r["ack"]==1,"FIN waits for missing packet")
	ack();check(utp_sacked(decoded,out,3) && h["window"]==16,"SACK held FIN")
	check(put(4,0,1,1)==0 && put(2,1,0,0)==-1 && r["fin"]==3,"post-FIN and conflicting FIN rejected")
	check(put(2,0,4,0)==1 && r["ack"]==3 && r["eof"],"FIN follows all preceding data")
	check(utp_rx_take(r,out,4)==4 && out[4]==3 && utp_rx_take(r,out,4)==-1,"bytes precede EOF")
	check(put(3,1,0,0)==2 && put(4,0,1,0)==0,"repeated FIN and later data")
	setup(10,8)
	check(put(10,1,3,11)==1 && r["eof"],"FIN payload")
	check(utp_rx_take(r,out,2)==2 && out[1]==11 && out[2]==12,"partial FIN payload")
	check(utp_rx_take(r,out,2)==1 && out[1]==13 && utp_rx_take(r,out,2)==-1,"final FIN byte then EOF")
	setup(5,8)
	check(put(7,0,4,0)==1 && put(6,0,2,0)==1,"data arrives beyond a future FIN")
	check(put(5,1,0,0)==1 && r["used"]==0 && r["ack"]==5 && utp_rx_take(r,out,8)==-1,"FIN excludes previously held later packets")
}
