function ice_hex_byte(hex,at) {
	return (index("0123456789abcdef",tolower(substr(hex,at,1)))-1)*16+index("0123456789abcdef",tolower(substr(hex,at+1,1)))-1
}
function ice_hex(b,at,n,    out,i) {
	for(i=0;i<n;i++)out=out sprintf("%02x",b[at+i])
	return out
}
function ice_header(r,kind,transaction,    i) {
	if(length(transaction)!=24||transaction!~/^[A-Fa-f0-9]+$/)return 0
	for(i in r)delete r[i]
	for(i=1;i<=20;i++)r[i]=0
	be_put(r,1,kind,2);be_put(r,5,554869826,4)
	for(i=1;i<=12;i++)r[8+i]=ice_hex_byte(transaction,i*2-1)
	return 21
}
function ice_text(r,at,type,text,    i,len,pad,ord) {
	for(i=0;i<128;i++)ord[sprintf("%c",i)]=i
	len=length(text);pad=int((len+3)/4)*4
	be_put(r,at,type,2);be_put(r,at+2,len,2)
	for(i=1;i<=pad;i++)r[at+3+i]=(i<=len?ord[substr(text,i,1)]:0)
	return at+4+pad
}
function ice_tail(r,at,    i) {
	for(i=at;i<at+32;i++)r[i]=0
	be_put(r,at,8,2);be_put(r,at+2,20,2)
	be_put(r,at+24,32808,2);be_put(r,at+26,4,2)
	be_put(r,3,at+11,2)
	return at+31
}
function ice_stun_request(r,transaction,username,role,tie,priority,nominate,    at,i,parts) {
	if(length(username)>508||split(username,parts,":")!=2||length(parts[1])<4||length(parts[1])>256||length(parts[2])<4||length(parts[2])>256||username!~/^[A-Za-z0-9+\/]+:[A-Za-z0-9+\/]+$/)return 0
	if((role!="controlling"&&role!="controlled")||!ice_tie_valid(tie)||priority<1||priority>2147483647||priority!=int(priority))return 0
	if((nominate!=0&&nominate!=1)||(nominate&&role!="controlling"))return 0
	at=ice_header(r,1,transaction);if(!at)return 0
	at=ice_text(r,at,6,username)
	be_put(r,at,36,2);be_put(r,at+2,4,2);be_put(r,at+4,priority,4);at+=8
	be_put(r,at,role=="controlling"?32810:32809,2);be_put(r,at+2,8,2)
	for(i=1;i<=8;i++)r[at+3+i]=ice_hex_byte(tie,i*2-1)
	at+=12
	if(nominate){be_put(r,at,37,2);be_put(r,at+2,0,2);at+=4}
	return ice_tail(r,at)
}
function ice_stun_response(r,b,n,code,address,port,unknown,    at,i,len,reason,count) {
	if(be_get(b,1,2)!=1)return 0
	at=ice_header(r,code?273:257,ice_hex(b,9,12));if(!at)return 0
	if(!code){
		len=length(address)/2
		if((len!=4&&len!=16)||address!~/^[A-Fa-f0-9]+$/||port<1||port>65535||port!=int(port))return 0
		be_put(r,at,32,2);be_put(r,at+2,len+4,2);r[at+4]=0;r[at+5]=(len==4?1:2)
		be_put(r,at+6,xor32(port,8466),2)
		for(i=1;i<=len;i++)r[at+7+i]=xor32(ice_hex_byte(address,i*2-1),b[i+4])
		at+=len+8
	}else{
		if(code<300||code>699||code!=int(code))return 0
		reason=(code==487?"Role Conflict":code==420?"Unknown Attribute":code==401?"Unauthorized":code==400?"Bad Request":"Error")
		at=ice_text(r,at,9,"0000" reason)
		for(i=25;i<=28;i++)r[i]=0
		r[27]=int(code/100);r[28]=code%100
		if(code==420){
			count=unknown["n"];if(count<1||count>512||count!=int(count))return 0
			be_put(r,at,10,2);be_put(r,at+2,count*2,2)
			for(i=1;i<=count;i++){if(unknown[i]<0||unknown[i]>32767||unknown[i]!=int(unknown[i]))return 0;be_put(r,at+2+i*2,unknown[i],2)}
			if(count%2){r[at+4+count*2]=0;r[at+5+count*2]=0}
			at+=4+int((count*2+3)/4)*4
		}
	}
	return ice_tail(r,at)
}
