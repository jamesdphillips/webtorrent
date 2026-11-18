function fail() { print "webtorrent: invalid UDP tracker URL" > "/dev/stderr"; exit 1 }
{
    if(NR!=1 || $0!~/^udp:\/\// || $0~/[[:space:][:cntrl:]\\]/) fail()
    text=substr($0,7); sub(/#.*/,"",text)
    if(match(text,/[\/?]/)) { authority=substr(text,1,RSTART-1); path=substr(text,RSTART) }
    else { authority=text; path="" }
    if(substr(authority,1,1)=="[") {
        at=index(authority,"]:"); if(!at) fail()
        host=substr(authority,2,at-2); port=substr(authority,at+2)
        gsub(/%25/,"%",host)
        if(host!~/^[0-9A-Fa-f:]+(%[A-Za-z0-9_.-]+)?$/) fail()
    } else {
        host=authority; sub(/:[^:]*$/,"",host)
        port=substr(authority,length(host)+2)
        if(host!~/^[A-Za-z0-9][A-Za-z0-9.-]*$/) fail()
    }
    if(length(host)>255 || port!~/^[0-9]+$/ || port+0<1 || port+0>65535) fail()
    print host > (directory "/host")
    printf "%.0f\n",port > (directory "/port")
    printf "%s",path > (directory "/url-data")
}
