function wt_quote_hex(hex,max,allow_nul,    b,i,c){
	if(length(hex)%2||length(hex)>2*max||hex~/[^0-9a-fA-F]/)return ""
	hex=tolower(hex)
	for(i=1;i<=length(hex);i+=2){
		c=json_hex_byte(hex,i);if(!allow_nul&&!c)return ""
		b[(i+1)/2]=c
	}
	return json_quote(b,length(hex)/2)
}
function wt_base(s,    text,token){
	if(!s["ready"])return ""
	text="{\"action\":\"announce\",\"info_hash\":"json_id_quote(s["hash"]) ",\"peer_id\":"json_id_quote(s["self"])
	if("trackerid" in s){
		token=wt_quote_hex(s["trackerid"],1048576,1);if(token=="")return ""
		text=text",\"trackerid\":"token
	}
	return text
}
# Offers contain hex id/sdp fields. Reserve pending IDs before publishing them.
function wt_announce(s,event,left,down,up,offers,n,    text,i,id,sdp,used){
	text=wt_base(s)
	if(text==""||event!~/^(started|stopped|completed)?$/||!wt_uint(n,5))return ""
	n+=0
	if(!wt_uint(left,9007199254740991)||!wt_uint(down,9007199254740991)||!wt_uint(up,9007199254740991))return ""
	if((event=="stopped"||event=="completed")&&n)return ""
	text=text sprintf(",\"left\":%.0f,\"downloaded\":%.0f,\"uploaded\":%.0f",left,down,up)
	if(event!="")text=text",\"event\":\""event"\""
	if(event=="stopped"||event=="completed")return text"}"
	text=text",\"numwant\":"n",\"offers\":["
	for(i=1;i<=n;i++){
		id=json_id_quote(offers[i,"id"]);sdp=wt_quote_hex(offers[i,"sdp"],65536,0)
		if(id==""||sdp==""||offers[i,"sdp"]==""||!(("pending" SUBSEP tolower(offers[i,"id"])) in s))return ""
		if(id in used)return ""
		used[id]=1
		text=text (i==1?"":",")"{\"offer_id\":"id",\"offer\":{\"type\":\"offer\",\"sdp\":"sdp"}}"
	}
	return text"]}"
}
function wt_answer(s,peer,id,sdp,    text,p,o,d){
	text=wt_base(s);p=json_id_quote(peer);o=json_id_quote(id);d=wt_quote_hex(sdp,65536,0)
	if(text==""||p==""||o==""||d==""||sdp==""||tolower(peer)==s["self"]||!(("seen" SUBSEP tolower(peer) SUBSEP tolower(id)) in s))return ""
	return text",\"to_peer_id\":"p",\"offer_id\":"o",\"answer\":{\"type\":\"answer\",\"sdp\":"d"}}"
}
