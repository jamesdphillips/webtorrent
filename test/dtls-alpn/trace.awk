# Parse independent OpenSSL DTLS Hello traces, not the production codec.
function number(at,n,    v,i){for(i=0;i<n;i++)v=v*256+b[at+i];return v}
function hello(    at,end,len,type,names,n,s,i,labels){
 if(!kind)return
 if(count<12||b[1]!=(kind=="ClientHello"?1:2))exit 1
 at=48+b[47];if(kind=="ClientHello"){at+=1+b[at];at+=2+number(at,2);at+=1+b[at]}else at+=3
 if(at==count+1)end=at;else{end=at+2+number(at,2);at+=2}
 if(end>count+1)exit 1
 while(at<end){
  type=number(at,2);len=number(at+2,2)
  if(at+4+len>end)exit 1
  if(type==16){
   names=at+6;while(names<at+4+len){n=b[names++];s="";for(i=0;i<n;i++)s=s sprintf("%c",b[names++]);labels=labels (labels!=""?",":"") s}
  }
  at+=4+len
 }
 print kind,(labels!=""?labels:"none")
 if(kind=="ClientHello"){client_seen++;client_labels=labels}else{server_seen++;server_labels=labels}
 kind="";for(i in b)delete b[i];count=0
}
/^(>>>|<<<)/{hello();if($NF=="ClientHello"||$NF=="ServerHello")kind=$NF;next}
kind{for(i=1;i<=NF;i++)if($i~/^[0-9a-f][0-9a-f]$/)b[++count]=(index("0123456789abcdef",substr($i,1,1))-1)*16+index("0123456789abcdef",substr($i,2,1))-1}
END{
 hello()
 if(!client_seen)exit 1
 if(direction=="client"&&client_labels!="webrtc,c-webrtc")exit 1
 if(expected=="reject"){if(server_seen)exit 1}
 else if(!server_seen||(expected=="none"?server_labels!="":server_labels!=expected))exit 1
}
