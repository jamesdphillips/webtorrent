# One reader publishes at most four offers. The controller removes ready last.
function mark(name,value,    path){path=ENVIRON["WS_WORK"]"/"name;print value > path;close(path)}
function present(name,    path,line,found){path=ENVIRON["WS_WORK"]"/"name;found=(getline line < path)>0;close(path);return found}
function peer_hex(b,n,    at,text){for(at=1;at<=n;at++)text=text sprintf("%02x",b[at]);return text}
function peer_offer(value,raw,n,    slot,name){
	for(slot=1;slot<=4;slot++)if(!present("signal"slot".ready"))break
	if(slot>4){mark("offer-dropped",++dropped);return}
	name="signal"slot
	mark(name".json",peer_hex(raw,n));mark(name".peer",value["peer"])
	mark(name".id",value["offerid"]);mark(name".sdp",value["sdp"])
	mark(name".ready",now)
}
BEGIN{
	if(!wsh_init(h,ENVIRON["WS_EXPECTED"])||!ws_init(s,m,1,65536)||!wt_init(tr,ENVIRON["WT_HASH"],ENVIRON["WT_PEER"]))exit 1
}
$1=="time"{if(!wt_uint($2,9007199254690991)||$2+0<now)exit 1;now=$2+0;next}
{
	for(i=1;i<=NF;i++){
		if(!h["done"]){event=wsh_byte(h,$i);if(event==1)mark("upgraded",h["bytes"])}
		else{
			event=ws_byte(s,m,$i,out)
			if(event==1){
				if(out["opcode"]!=1||!json_parse(j,out,out["size"],tree))mark("message-rejected",++rejected)
				else{
					code=wt_message(tr,tree,now,value)
					if("trackerid" in tr)mark("tracker-id",tr["trackerid"])
					if(code==1)mark("update",++updates" " ("complete" in value?value["complete"]:"-")" " ("incomplete" in value?value["incomplete"]:"-")" " ("interval" in value?value["interval"]:"-"))
					else if(code==2)peer_offer(value,out,out["size"])
					else if(code==3)peer_answer(value,out,out["size"])
					else if(code==4){mark("failed","tracker failure");exit 1}
					else if(code<0)mark("message-rejected",++rejected)
				}
			}else if(event==2){
				for(slot=1;slot<=4;slot++)if(!present("ping"slot))break
				if(slot>4){mark("failed","tracker ping capacity");exit 1}
				mark("ping"slot,peer_hex(out,out["size"]))
			}else if(event==4){mark("close-body",peer_hex(out,out["size"]));mark("closed",out["code"])}
		}
		if(event<0){mark("failed","WebSocket protocol error");exit 1}
	}
}
END{if(!h["done"]||!s["got-close"]||h["failed"]||s["failed"])exit 1}
