# Supplied ICE foundations cannot contain '_'; reserve it for internal fallback names.
function ice_local_foundation(s,base,type,foundation,tcp,    parts,key) {
	if(type=="")type="host"
	if(type!~/^(host|srflx|prflx|relay)$/)return ""
	key="local-foundation" SUBSEP type SUBSEP base
	if(ice_endpoint_valid(base)){split(base,parts,":");key="local-foundation" SUBSEP type SUBSEP parts[1] SUBSEP parts[2] SUBSEP parts[4]}
	key=ice_net_key(key,tcp)
	if(foundation!=""){
		if(foundation!~/^[A-Za-z0-9+\/]+$/||length(foundation)>32)return ""
		if(!(key in s))s[key]=foundation
		return foundation
	}
	if(!(key in s))s[key]="_"++s["foundation-serial"]
	return s[key]
}
