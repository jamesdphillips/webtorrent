# DATA messages cannot interleave fragments; unordered SSNs carry no identity.
function sctp_rx_unordered_add(s,sid,t,    first){
    if(("u-head",sid) in s){
        first=s["u-head",sid];s["u-next",t]=first;s["u-prev",first]=t
    }
    s["u-head",sid]=t
}
function sctp_rx_unordered_remove(s,sid,t,    before,after){
    if(("u-prev",t) in s){before=s["u-prev",t]}
    if(("u-next",t) in s){after=s["u-next",t]}
    if(("u-prev",t) in s){
        if(("u-next",t) in s)s["u-next",before]=after
        else delete s["u-next",before]
    }else{
        if(("u-next",t) in s)s["u-head",sid]=after
        else delete s["u-head",sid]
    }
    if(("u-next",t) in s){
        if(("u-prev",t) in s)s["u-prev",after]=before
        else delete s["u-prev",after]
    }
    delete s["u-next",t];delete s["u-prev",t]
}
# Returns length, zero if incomplete, -1 on conflicting fragment layout.
function sctp_rx_unordered_length(s,sid,first,    i,t,want){
    for(i=0;i<s["capacity"];i++){
        t=(first+i)%4294967296
        if(!(("len",t) in s)){
            if((t-s["cum"]+4294967296)%4294967296<2147483648&&t!=s["cum"])return 0
            return -1
        }
        if(("held",t) in s)return 0
        want=(i?0:2)+s["flags",t]%2+4
        if(s["sid",t]!=sid||s["flags",t]!=want)return -1
        if(s["flags",t]%2)return i+1
    }
    return -1
}
function sctp_rx_take_unordered(s,sid,out,    key,first,count,i,j,t,total){
    for(key in out)delete out[key]
    if(s["failed"]||sid<0||sid>=s["streams"]||sid!=int(sid))return -1
    if(!(("u-head",sid) in s))return 0
    first=s["u-head",sid]
    while(1){
        count=sctp_rx_unordered_length(s,sid,first)
        if(count<0){s["failed"]=1;return -1}
        if(count)break
        if(!(("u-next",first) in s))return 0
        first=s["u-next",first]
    }
    out["stream"]=sid;out["unordered"]=1;out["ppid"]=s["ppid",first]
    for(i=0;i<count;i++){
        t=(first+i)%4294967296
        for(j=1;j<=s["len",t];j++)out[++total]=s["b",t,j]
        sctp_rx_forget(s,t,0)
    }
    return total
}
