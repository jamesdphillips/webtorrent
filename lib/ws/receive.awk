# One byte per call. 0 waits, 1 message, 2 ping, 3 pong, 4 close, -1 fails.
function ws_byte(s,m,b,out,    opcode,small,value){
	if(s["failed"])return -1
	if(!s["ready"]||!ws_uint(b,255)||s["got-close"])return ws_bad(s,m,1002)
	if(s["phase"]=="first"){
		opcode=b%16
		if(int(b/16)%8||(opcode!=0&&opcode!=1&&opcode!=2&&opcode!=8&&opcode!=9&&opcode!=10))return ws_bad(s,m,1002)
		s["fin"]=int(b/128);s["opcode"]=opcode
		if(opcode>=8&&!s["fin"])return ws_bad(s,m,1002)
		if(opcode<8){
			if((!opcode&&!s["message-op"])||(opcode&&s["message-op"]))return ws_bad(s,m,1002)
			if(opcode)s["message-op"]=opcode
		}
		s["phase"]="second";return 0
	}
	if(s["phase"]=="second"){
		s["masked"]=int(b/128);small=b%128
		if(s["masked"]!=1-s["client"]||(s["opcode"]>=8&&small>125))return ws_bad(s,m,1002)
		if(small<126){s["length"]=small;return ws_header(s,m,out)}
		s["width"]=(small==126?2:8);s["extended"]=s["length"]=0;s["phase"]="extended";return 0
	}
	if(s["phase"]=="extended"){
		if(s["width"]==8&&!s["extended"]&&b>=128)return ws_bad(s,m,1002)
		s["length"]=s["length"]*256+b;s["extended"]++
		if(s["length"]>s["limit"])return ws_bad(s,m,1009)
		if(s["extended"]<s["width"])return 0
		if((s["width"]==2&&s["length"]<126)||(s["width"]==8&&s["length"]<65536))return ws_bad(s,m,1002)
		return ws_header(s,m,out)
	}
	if(s["phase"]=="mask"){
		s["mask",++s["mask-position"]]=b
		if(s["mask-position"]==4){
			s["phase"]="payload"
			if(!s["length"])return ws_finish(s,m,out)
		}
		return 0
	}
	if(s["phase"]!="payload")return ws_bad(s,m,1002)
	value=(s["masked"]?xor32(b,s["mask",s["position"]%4+1]):b);s["position"]++
	if(s["opcode"]>=8)s["control",s["position"]]=value
	else m[++s["message-size"]]=value
	return s["position"]==s["length"]?ws_finish(s,m,out):0
}
