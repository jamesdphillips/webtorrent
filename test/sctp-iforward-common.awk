function forward(s,cum,sid,u,mid,    entries,p,n){
	if(sid>=0){entries[1,"sid"]=sid;entries[1,"unordered"]=u;entries[1,"mid"]=mid}
	n=sctp_iforward(p,5000,5000,1,cum,entries,sid>=0)
	check(n&&sctp_valid(p,n,1),"I-FORWARD CRC/tag")
	return sctp_irx_forward(s,p,n,13)
}
function save(s,    key){for(key in saved)delete saved[key];for(key in s)saved[key]=s[key]}
function same(s,    key){for(key in saved)if(!(key in s)||saved[key]!=s[key])return 0;for(key in s)if(!(key in saved))return 0;return 1}
