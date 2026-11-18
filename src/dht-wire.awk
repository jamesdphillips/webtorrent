# Hex strings are prefixed with x: awk strings cannot retain NUL bytes.
function hx(text,    i,out) {out="x";for(i=1;i<=length(text);i++)out=out sprintf("%02x",ord[substr(text,i,1)]);return out}
function num(text,    i,n){n=0;for(i=1;i<=length(text);i++)n=n*16+index("0123456789abcdef",substr(text,i,1))-1;return n}
function raw(at,len,    i,out){out="x";for(i=0;i<len;i++)out=out sprintf("%02x",b_bytes[at+i]);return out}
function blob(node){return b_type[node]=="s" ? "x" b_hex(node) : ""}
function hs(text){return substr(hx((length(text)-1)/2 ":"),2) substr(text,2)}
function hi(n){return substr(hx("i" sprintf("%.0f",n) "e"),2)}
function emit(ep,text,    i){if(length(text)>2048)return;print ep,"x" text > (dir "/send")}
function endpoint(text,    n,ip,port){
 n=length(text)-1;port=substr(text,n-2,4)
 if(n==12)return "x1002" port substr(text,2,8) "0000000000000000000000000000000000000000"
 if(n==36)return "x1c1e" port "00000000" substr(text,2,32) "00000000"
 return ""
}
function compact(ep){return "x" (fam(ep)==2 ? substr(ep,10,8) : substr(ep,18,32)) substr(ep,6,4)}
function fam(ep){return num(substr(ep,4,2))}
function host(ep,    text,i){
 if(fam(ep)==2){for(i=10;i<18;i+=2)text=text (i>10?".":"") num(substr(ep,i,2))}
 else {for(i=18;i<50;i+=4)text=text (i>18?":":"") sprintf("%x",num(substr(ep,i,4)))}
 return text
}
function distance(a,b,    i,out){out="x";for(i=2;i<=40;i+=2)out=out sprintf("%02x",xor32(num(substr(a,i,2)),num(substr(b,i,2))));return out}
function prefix(a,b,    i,n,d){
 for(i=2;i<=41;i++) {
  d=xor32(num(substr(a,i,1)),num(substr(b,i,1)))
  if(d){n=(i-2)*4;while(d<8){n++;d*=2}return n}
 }
 return 160
}
function query(ep,method,target,tok,    tx,args,msg){
 do {counter=(counter+1)%4294967296;tx=sprintf("x%08x",counter)}while(tx in pe)
 args="64323a6964" hs(own)
 if(method=="find_node")args=args "363a746172676574" hs(target) "343a77616e746c323a6e34323a6e3665"
 if(method=="get_peers" || method=="announce_peer")args=args "393a696e666f5f68617368" hs(target)
 if(method=="announce_peer")args=args "343a706f7274" hi(listen) "353a746f6b656e" hs(tok)
 msg="64313a61" args "65313a71" hs(hx(method)) "313a74" hs(tx) "313a79313a7165"
 pe[tx]=ep;pm[tx]=method;pt[tx]=target;pd[tx]=now+3000;pi[tx]=cid[ep]
 emit(ep,msg)
}
function response(ep,tx,body){emit(ep,"64313a72" body "65313a74" hs(tx) "313a79313a7265")}
function error(ep,tx,code){emit(ep,"64313a656c" hi(code) "353a6572726f7265313a74" hs(tx) "313a79313a6565")}
BEGIN {for(w_i=1;w_i<256;w_i++)ord[sprintf("%c",w_i)]=w_i}
function asc(text){return substr(hx(text),2)}
function valid_endpoint(ep,    f,ip){
 f=fam(ep);if(length(ep)!=57 || num(substr(ep,6,4))==0)return 0
 if(f==2){ip=num(substr(ep,10,2));return ip>0 && ip<224}
 return f==30 && substr(ep,18,32)!="00000000000000000000000000000000" && substr(ep,18,2)!="ff"
}
