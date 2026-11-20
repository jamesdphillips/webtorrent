BEGIN{
    scenario="controlled ICE chooses the highest accepted nomination"
    check(ice_reset(s,p,q,t,"controlled","8000000000000000",0,50),"session")
    for(i=1;i<=2;i++){
        locals[i]=ice_endpoint(4,"7f000001",11110+i,0)
        remotes[i]=ice_endpoint(4,"7f000001",22221,0)
        ice_local(s,locals[i],1001-i,locals[i],1,1,"local"i,"host")
        ice_pair(s,p,1,1,locals[i],remotes[i],"pair"i,1001-i,900)
        check(ice_trigger(s,p,q,t,i,1),"accept nomination "i)
    }
    check(ice_prepare(s,p,q,100),"prepare")
    first=ice_test_send(0);first_nonce=wire_nonce
    second=ice_test_send(50);second_nonce=wire_nonce
    check(t[first,"pair"]==1&&t[second,"pair"]==2,"both accepted nominations sent")
    ice_test_reply(11112)
    check(ice_deliver(s,p,q,t,second_nonce,remotes[2],locals[2],reply,60)==1,"lower-priority success arrives first")
    lower=p[2,"valid"]
    check(s["selected",1,1]==""&&s["state"]=="Running","higher accepted nomination must finish before completion")
    ice_test_reply(11111)
    check(ice_deliver(s,p,q,t,first_nonce,remotes[1],locals[1],reply,70)==1,"canceled higher-priority check still correlates")
    check(p[s["selected",1,1],"base"]==locals[1],"highest accepted nomination wins regardless of reply order")
    check(p[lower,"nominated"]&&p[s["selected",1,1],"nominated"],"both accepted nominations recorded")
    check(ice_trigger(s,p,q,t,2,1),"lower nominated path retry still answered")
    check(p[s["selected",1,1],"base"]==locals[1],"lower nomination cannot downgrade")
    setup_pairs()
    check(ice_trigger(s,p,q,t,2,1)&&ice_trigger(s,p,q,t,1,1),"lower check queued before higher nomination")
    token=ice_test_send(0);nonce=wire_nonce
    check(t[token,"pair"]==2,"lower check starts first")
    ice_test_reply(11112);ice_deliver(s,p,q,t,nonce,remotes[2],locals[2],reply,10)
    check(s["state"]=="Running"&&s["selected",1,1]=="","unsent higher triggered check prevents premature completion")
    token=ice_test_send(50);nonce=wire_nonce
    check(t[token,"pair"]==1&&t[token,"remote-nominate"],"higher nomination survives lower success")
    ice_test_reply(11111);ice_deliver(s,p,q,t,nonce,remotes[1],locals[1],reply,60)
    check(s["state"]=="Completed"&&p[s["selected",1,1],"base"]==locals[1],"higher validated path completes")
    setup_pairs()
    first=ice_test_send(0);first_nonce=wire_nonce
    ice_test_reply(11111);ice_deliver(s,p,q,t,first_nonce,remotes[1],locals[1],reply,10)
    second=ice_test_send(50);second_nonce=wire_nonce
    ice_test_reply(11112);ice_deliver(s,p,q,t,second_nonce,remotes[2],locals[2],reply,60)
    check(ice_trigger(s,p,q,t,2,1)&&p[s["selected",1,1],"base"]==locals[2],"validated lower path nominated")
    check(ice_trigger(s,p,q,t,1,1)&&p[s["selected",1,1],"base"]==locals[1],"higher validated nomination upgrades selected path")
}
function setup_pairs(    i){
    check(ice_reset(s,p,q,t,"controlled","8000000000000000",0,50),"new session")
    for(i=1;i<=2;i++){
        ice_local(s,locals[i],1001-i,locals[i],1,1,"local"i,"host")
        ice_pair(s,p,1,1,locals[i],remotes[i],"pair"i,1001-i,900)
    }
    check(ice_prepare(s,p,q,100),"new checklist")
}
