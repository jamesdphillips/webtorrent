function app_init(){if(peer_max=="")peer_max=65536;aq["head"]=aq["send-head"]=1;return uint(peer_max,65536)&&peer_max&&length(app_directory)>0}
function app_hex(hex,b,    i,n){
	array_clear(b)
	if(hex=="-")return 0
	n=length(hex)/2
	if(n<1||n>65536||n!=int(n)||hex!~/^[0-9a-f]+$/)return -1
	for(i=1;i<=n;i++)b[i]=hex_byte(hex,i*2-1)
	return n
}
function app_sid(sid){return sid>=0&&sid<65535&&sid==int(sid)&&sid<association["outbound"]&&sid<association["inbound"]}
function app_open(sid,label,protocol,mode,value,    a,b,nl,np,i,n,data,f){
	if(!app_mode(mode,value,f))return 0
	if(!app_sid(sid))return 0
	sid+=0
	if(sid%2!=(dtls_client?0:1)||(sid in channels)||channels["count"]>=64)return 0
	nl=app_hex(label,a);np=app_hex(protocol,b);n=12+nl+np
	if(nl<0||np<0||n>65536||!utf8_valid(a,1,nl)||!utf8_valid(b,1,np)||aq["bytes"]+n>130048)return 0
	for(i=1;i<=12;i++)data[i]=0
	data[1]=3;data[2]=f["type"];be_put(data,3,256,2);be_put(data,5,f["value"],4);be_put(data,9,nl,2);be_put(data,11,np,2)
	for(i=1;i<=nl;i++)data[12+i]=a[i]
	for(i=1;i<=np;i++)data[12+nl+i]=b[i]
	if(!app_queue_put(data,n,sid,0,50,1))return 0
	channels[sid]="opening";channels["count"]++;channels[sid,"next"]=1
	channels[sid,"unordered"]=(f["type"]>=128);channels[sid,"policy"]=f["policy"];channels[sid,"value"]=f["value"]
	channels[sid,"label"]=label;channels[sid,"protocol"]=protocol;opened=1
	channels[sid,"priority"]=256
	return 1
}
function app_send(sid,ppid,hex,    size,data,wire){
	if(!app_sid(sid))return 0
	sid+=0
	if(!(sid in channels)||channels[sid,"closing"]||(ppid!=51&&ppid!=53))return 0
	size=app_hex(hex,data);if(size<0||(ppid==51&&!utf8_valid(data,1,size)))return 0
	wire=ppid
	if(!size){wire=(ppid==51?56:57);data[1]=0;size=1}
	if(!app_queue_put(data,size,sid,channels[sid,"next"],wire,0))return 0
	sent=1;return 1
}
function app_limit_ready(    i){
 for(i=0;i<aq["count"];i++)if(aq[(aq["head"]+i)%128,"size"]>peer_max)return 0
 return 1
}
function app_command(){
	if($1=="consume")return NF==3&&app_consume($3)
	if($1=="pmtu-off")return NF==2&&(!pmtu["ready"]||(sctp_pmtu_disable(pmtu,now)&&sctp_send_mtu(tx,pmtu["mtu"])))
	if(association["state"]!="ESTABLISHED")return 0
	if($1=="pmtu-path")return NF==6&&channel_pmtu_path($3,$4,$5,$6)
	if($1=="pmtu-wire")return NF==6&&sctp_pmtu_wire(pmtu,$3,$4,$5,$6,now)
	if($1=="data-mtu")return NF==3&&sctp_send_mtu(tx,$3)
 if($1=="peer-limit")return NF==3&&$3~/^[1-9][0-9]*$/&&uint($3,65536)&&(peer_max=$3)
 if($1=="peer-limit-ready")return NF==2&&app_limit_ready()
	if($1=="open")return (NF>=5&&NF<=7)&&app_open($3,$4,$5,$6,$7)
	if($1=="send")return NF==5&&app_send($3,$4,$5)
	if($1=="close")return NF==3&&app_close($3)
	return 0
}
function app_message(b,n,sid,    ppid,fields,label,protocol,data){
	ppid=b["ppid"]
	if(ppid==50){
		if(b["unordered"])return 0
		if(n==1&&b[1]==2){
			if(!(sid in channels)||channels[sid]!="opening")return 0
			channels[sid]="open"
			return app_notice("OPEN",sid,50,data,0)
		}
		if(!app_sid(sid)||(sid in channels)||channels["count"]>=64||!dcep_open(b,n,sid,!dtls_client,fields,1)||(fields["policy"]&&!association["pr"]))return 0
		data[1]=2;if(!app_queue_put(data,1,sid,0,50,1))return 0
		label=be_get(b,9,2);protocol=be_get(b,11,2)
		channels[sid]="open";channels["count"]++;channels[sid,"next"]=1;opened=1
		channels[sid,"unordered"]=fields["unordered"]
		channels[sid,"policy"]=fields["policy"];channels[sid,"value"]=fields["reliability"]
		channels[sid,"priority"]=fields["priority"]
		channels[sid,"label"]=(label?bytes_hex(b,13,label):"-")
		channels[sid,"protocol"]=(protocol?bytes_hex(b,13+label,protocol):"-")
		return app_notice("OPEN",sid,50,data,0)
	}
	if(!(sid in channels)||(ppid!=51&&ppid!=53&&ppid!=56&&ppid!=57))return 0
	if(b["unordered"]&&!channels[sid,"unordered"])return 0
	if(ppid==56||ppid==57){n=0;ppid=(ppid==56?51:53)}
	if(ppid==51&&!utf8_valid(b,1,n))return 0
	return app_notice("MESSAGE",sid,ppid,b,n)
}
