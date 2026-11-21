# The first two security flags are the high bits of the cookie's first base64 digit.
function turn_nonce_features(hex,    cookie,i,value){
	for(i=1;i<=13&&i*2<=length(hex);i++)cookie=cookie sprintf("%c",ice_hex_byte(hex,2*i-1))
	if(substr(cookie,1,9)!="obMatJos2")return -1
	if(length(cookie)!=13||substr(cookie,10)!~/^[A-Za-z0-9+\/]+$/)return -2
	return index("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/",substr(cookie,10,1))-1
}
