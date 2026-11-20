# One selected five-tuple per state. Callers supply authenticated replies only.
function ice_consent_time(now){return now>=0&&now<=9007199254710991&&now==int(now)}
function ice_consent_interval(delay){return delay>=4000&&delay<=6000&&delay==int(delay)}
function ice_consent_begin(s,t,base,peer,confirmed,now,delay,generation,    key){
    if(!ice_endpoint_valid(base)||!ice_endpoint_valid(peer)||substr(base,1,2)!=substr(peer,1,2)||!ice_consent_time(confirmed)||!ice_consent_time(now)||confirmed>now||now-confirmed>=30000||!ice_consent_interval(delay)||generation<1||generation>9007199254740991||generation!=int(generation)||generation<=s["generation"])return 0
    for(key in s)delete s[key]
    for(key in t)delete t[key]
    s["generation"]=generation;s["state"]="active";s["base"]=base;s["peer"]=peer
    s["clock"]=now;s["expires"]=confirmed+30000;s["due"]=now+delay;s["rto"]=500
    return 1
}
function ice_consent_end(s,t,state,    key){
    for(key in t)delete t[key]
    s["state"]=state
}
function ice_consent_drop(t,nonce,    key){key="t" nonce;delete t[key];delete t[key,"until"];t["n"]--}
function ice_consent_ready(s,t,now,    key){
    if(!ice_consent_time(now)||now<s["clock"]||s["state"]!="active")return 0
    s["clock"]=now
    if(now>=s["expires"]){ice_consent_end(s,t,"expired");return 0}
    for(key in t)if(length(key)==25&&substr(key,1,1)=="t"&&now>=t[key,"until"])ice_consent_drop(t,substr(key,2))
    return 1
}
function ice_consent_due(s,t,now){return ice_consent_ready(s,t,now)&&now>=s["due"]}
function ice_consent_send(s,t,now,nonce,delay,    i,timeout,key){
    if(!ice_consent_interval(delay)||length(nonce)!=24||nonce!~/^[0-9a-f]+$/||!ice_consent_due(s,t,now)||t["n"]>=8)return 0
    for(i=0;i<8;i++)if("x"s["recent",i]=="x"nonce)return 0
    s["recent",s["serial"]%8]=nonce;s["serial"]++
    timeout=16*s["rto"];if(timeout>30000)timeout=30000
    key="t" nonce;t[key]=now;t[key,"until"]=now+timeout;t["n"]++
    s["due"]=now+delay
    return 1
}
function ice_consent_reply(s,t,now,nonce,source,destination,code,    sample,key){
    key="t" nonce
    if(length(nonce)!=24||nonce!~/^[0-9a-f]+$/||(code!=0&&(code<300||code>699||code!=int(code)))||!ice_consent_ready(s,t,now)||!(key in t)||"x"source!="x"s["peer"]||"x"destination!="x"s["base"])return 0
    sample=now-t[key];ice_consent_drop(t,nonce)
    if(code==403){ice_consent_end(s,t,"revoked");return -1}
    if(code)return 0
    rto_sample(s,sample,500,60000,1)
    s["expires"]=now+30000
    return 1
}
