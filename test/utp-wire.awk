function fail(message){print "FAIL: " message > "/dev/stderr";exit 1}
function check(ok,message){if(!ok)fail(message)}
function parse(hex,    i,j,v){
	for(i in packet)delete packet[i]
	for(i=1;i<=length(hex);i+=2){v=0;for(j=i;j<i+2;j++)v=v*16+index("0123456789abcdef",substr(hex,j,1))-1;packet[(i+1)/2]=v}
	return length(hex)/2
}
function hex(b,n,    i,text){for(i=1;i<=n;i++)text=text sprintf("%02x",b[i]);return text}
function header(type,id,time,delay,window,seq,ack){
	h["type"]=type;h["id"]=id;h["time"]=time;h["delay"]=delay;h["window"]=window;h["seq"]=seq;h["ack"]=ack;h["sack_len"]=0
}
BEGIN{
	header(4,65535,305419896,0,65536,65535,0)
	n=utp_encode(h,data,0,out)
	check(hex(out,n)=="4100ffff123456780000000000010000ffff0000","SYN bytes")
	check(utp_decode(out,n,got) && got["id"]==65535 && got["seq"]==65535,"SYN fields")
	header(2,65535,287454020,2864434397,65535,42,65535)
	n=utp_encode(h,data,0,out)
	check(hex(out,n)=="2100ffff11223344aabbccdd0000ffff002affff","STATE bytes")
	header(0,4608,16909060,287454020,65536,0,65535)
	data[1]=0;data[2]=255;data[3]=10;data[4]=13
	n=utp_encode(h,data,4,out)
	check(hex(out,n)=="010012000102030411223344000100000000ffff00ff0a0d","binary DATA bytes")
	check(utp_decode(out,n,got) && got["body"]==21 && got["size"]==4,"DATA boundary")
	header(2,1,0,0,65536,2,65534);h["sack_len"]=4
	h["sack",1]=5;h["sack",2]=0;h["sack",3]=0;h["sack",4]=128
	n=utp_encode(h,data,0,out)
	check(hex(out,n)=="210100010000000000000000000100000002fffe000405000080","SACK bytes")
	check(utp_decode(out,n,got),"SACK parse")
	check(utp_sacked(got,out,0) && utp_sacked(got,out,2) && utp_sacked(got,out,31),"SACK bit order and wrap")
	check(!utp_sacked(got,out,65535) && !utp_sacked(got,out,1) && !utp_sacked(got,out,32),"SACK missing/outside")
	n=parse("216300010000000000000000000100000002fffe0103deadbe000401000000")
	check(utp_decode(packet,n,got) && got["sack_at"]==28 && utp_sacked(got,packet,0),"unknown extension chain")
	n=parse("216300010000000000000000000100000002fffe0000")
	check(utp_decode(packet,n,got),"empty unknown extension")
	for(mode=1;mode<=9;mode++){
		n=parse("210100010000000000000000000100000002fffe000401000000")
		if(mode==1)n=19
		if(mode==2)packet[1]=32
		if(mode==3)packet[1]=81
		if(mode==4){packet[1]=1;packet[2]=0;n=20}
		if(mode==5){packet[2]=0;n=21}
		if(mode==6)packet[22]=3
		if(mode==7)packet[22]=8
		if(mode==8)packet[2]=2
		if(mode==9){packet[21]=1;n=32;packet[27]=0;packet[28]=4;for(i=29;i<=32;i++)packet[i]=0}
		check(!utp_decode(packet,n,got),"malformed packet " mode)
	}
	header(2,0,4294967295,4294967295,4294967295,0,0)
	check(utp_encode(h,data,0,out)==20,"maximum unsigned fields")
	h["seq"]=-1;check(!utp_encode(h,data,0,out),"negative sequence")
	h["seq"]=65536;check(!utp_encode(h,data,0,out),"oversized sequence")
	h["seq"]=0;h["sack_len"]=3;check(!utp_encode(h,data,0,out),"bad SACK encoder width")
	h["sack_len"]=0;h["type"]=0;data[1]=256
	check(!utp_encode(h,data,1,out) && !utp_encode(h,data,0,out),"invalid DATA")
	print "PASS: uTP header vectors, binary DATA, SACK bit order/wrap, extension chains, malformed rejection"
}
