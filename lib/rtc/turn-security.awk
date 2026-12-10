# The first two security flags are the high bits of the cookie's first base64 digit.
function turn_nonce_features(hex,    cookie,i,value){
	for(i=1;i<=13&&i*2<=length(hex);i++)cookie=cookie sprintf("%c",hex_byte(hex,2*i-1))
	if(substr(cookie,1,9)!="obMatJos2")return-1
	if(length(cookie)!=13||substr(cookie,10)!~/^[A-Za-z0-9+\/]+$/)return -2
	return index("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/",substr(cookie,10,1))-1
}
# Text validation; no normalization.
function turn_text(b,at,n,nonce,    i,count,c,escape){
 if(!utf8_valid(b,at,n))return 0
 for(i=at;i<at+n;i++){
  c=b[i];count+=(c<128||c>=192)
  if(!nonce){
   if(c<32||c==127||(c==194&&b[i+1]<160))return 0
  }else if(escape){
   if(c>127||c==10||c==13)return 0
   escape=0
  }else if(c==92)escape=1
  else if(c==34||c==127)return 0
  else if(c==13){
   if(i+2>=at+n||b[i+1]!=10||(b[i+2]!=9&&b[i+2]!=32))return 0
  }else if(c<32&&c!=9&&(c!=10||i==at||b[i-1]!=13))return 0
 }
 return escape?0:count+0
}
