function peer_pending_drop(slot,    id){
	id=pending[slot,"id"]
	if(("pending" SUBSEP id) in tr){delete tr["pending",id];tr["pending-count"]--}
	delete pending[slot,"id"];delete pending[slot,"issued"]
}
function peer_pending(slot,id,issued){
	if(slot!~/^[1-4]$/)return 0
	if(id=="-"&&issued=="-"){peer_pending_drop(slot);return 1}
	if(!json_id_quote(id)||id~/[^0-9a-f]/||!wt_uint(issued,9007199254690991)||issued+0>now)return 0
	if(pending[slot,"id"]==id)return pending[slot,"issued"]==issued+0
	peer_pending_drop(slot)
	pending[slot,"id"]=id;pending[slot,"issued"]=issued+0
	if(now-issued>=50000)return 1
	return wt_pending(tr,id,issued)
}
function peer_answer(value,raw,n,    slot,name){
	for(slot=1;slot<=4;slot++)if(pending[slot,"id"]==value["offerid"])break
	if(slot>4)return
	name="outgoing"slot
	if(present(name".ready")){mark("answer-dropped",++answers_dropped);return}
	mark(name".json",peer_hex(raw,n));mark(name".peer",value["peer"])
	mark(name".id",value["offerid"]);mark(name".sdp",value["sdp"])
	mark(name".ready",now)
}
$1=="pending"{
	if(NF!=4||!peer_pending($2,$3,$4))exit 1
	next
}
