# BEP 15 connect/announce messages; byte arrays keep 64-bit cookies exact.
function bad(message) { print "webtorrent: UDP tracker: " message > "/dev/stderr"; exit 1 }
{ for(i=1;i<=NF;i++) b[++n]=$i+0 }
END {
    if(mode=="delay") { if(attempt>8) attempt=8; printf "%.0f\n",15000*2^attempt; exit }
    if(mode=="valid") { exit !(now>=issued && now-issued<60000) }
    if(mode=="connect") {
        if(n!=4) bad("bad transaction ID")
        be_put(out,1,4497486125440,8)
        for(i=1;i<=4;i++) out[12+i]=b[i]
        size=16
    } else if(mode=="announce") {
        if(n!=56) bad("bad announce fields")
        for(i=1;i<=8;i++) out[i]=b[i]
        be_put(out,9,1,4)
        for(i=9;i<=52;i++) out[i+4]=b[i]
        for(i=53;i<=56;i++) out[i+36]=b[i]
        be_put(out,57,downloaded,8); be_put(out,65,left,8); be_put(out,73,uploaded,8)
        be_put(out,81,event,4); be_put(out,93,200,4); be_put(out,97,port,2)
        for(i=1;i<=98;i++) printf "%c",out[i]+0
        if(length(url)==0) printf "%c%c",2,0
        for(i=1;i<=length(url);i+=255) {
            block=substr(url,i,255)
            printf "%c%c%s",2,length(block),block
        }
        exit
    } else {
        if(n<8 || be_get(b,5,4)!=transaction) exit 2
        action=be_get(b,1,4)
        if(action==3) bad("server returned an error")
        if(action!=expected) exit 2
        if(action==0) {
            if(n<16) exit 2
            for(i=9;i<=16;i++) printf "%c",b[i] > cookie_file
            close(cookie_file)
            exit
        }
        if(n<20) exit 2
        interval=be_get(b,9,4); if(!interval) exit 2
        printf "%.0f\n",interval > interval_file; close(interval_file)
        stride=(family==2 ? 6 : 18)
        for(at=21;at+stride-1<=n;at+=stride) {
            port=be_get(b,at+stride-2,2); if(!port) continue
            if(family==2) host=b[at] "." b[at+1] "." b[at+2] "." b[at+3]
            else {
                host=""
                for(j=0;j<16;j+=2) host=host (j ? ":" : "") sprintf("%x",b[at+j]*256+b[at+j+1])
            }
            print host,port,"-"
        }
        exit
    }
    for(i=1;i<=size;i++) printf "%c",out[i]+0
}
