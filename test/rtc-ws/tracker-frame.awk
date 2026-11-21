BEGIN{if(!ws_init(s,m,0,65536))exit 1}
{
    for(i=1;i<=NF;i++){
        event=ws_byte(s,m,$i,out)
        if(event<0)exit 1
        if(event){
            if(++events!=1)exit 1
            if(event==1&&out["opcode"]==1){for(j=1;j<=out["size"];j++)printf "%c",out[j]}
            else if(event==3||event==4){
                printf "{\"control\":\"%s\",",(event==3?"pong":"close")
                if(event==4)printf "\"code\":%d,",out["code"]
                printf "\"hex\":\""
                for(j=1;j<=out["size"];j++)printf "%02x",out[j]
                print "\"}"
            }else exit 1
        }
    }
}
END{if(events!=1||s["failed"]||s["phase"]!="first")exit 1}
