function hash_decode(bytes,n,h,    i,at,value,count,levels,extra){
    if(n<49 || (bytes[1]!=21 && bytes[1]!=22 && bytes[1]!=23))return 0
    h["kind"]=bytes[1];h["root"]=""
    for(i=2;i<=33;i++)h["root"]=h["root"] sprintf("%02x",bytes[i])
    h["base"]=be_get(bytes,34,4);h["index"]=be_get(bytes,38,4)
    h["length"]=be_get(bytes,42,4);h["proof"]=be_get(bytes,46,4)
    if(h["base"]>52 || h["proof"]>52 || h["length"]<2 || h["length"]>512 || h["index"]%h["length"])return 0
    count=h["length"];levels=0
    while(count>1 && count%2==0){count/=2;levels++}
    if(count!=1)return 0
    extra=h["proof"]-levels+1;if(extra<0)extra=0
    return n==(h["kind"]==22?49+(h["length"]+extra)*32:49)
}
function hash_header(bytes,h,    i,hex,hi,lo){
    bytes[1]=h["kind"];hex="0123456789abcdef"
    for(i=0;i<32;i++){
        hi=index(hex,substr(h["root"],i*2+1,1))-1
        lo=index(hex,substr(h["root"],i*2+2,1))-1
        if(hi<0||lo<0)return 0
        bytes[i+2]=hi*16+lo
    }
    be_put(bytes,34,h["base"],4);be_put(bytes,38,h["index"],4)
    be_put(bytes,42,h["length"],4);be_put(bytes,46,h["proof"],4)
    return length(h["root"])==64
}
