function tracker_url(node,    url,at) {
    b_quote(node); url=b_text(node)
    at=index(url,":"); url=tolower(substr(url,1,at)) substr(url,at+1)
    if (url~/^(https?|udp):\/\// && url!~/[[:cntrl:][:space:]]/ && !tracker_seen[url]++)
        print url > (plan_dir "/trackers")
}
function tracker_plan(    node,tier,i,j) {
    printf "%.0f\n",total > (plan_dir "/total")
    printf "%s","" > (plan_dir "/trackers")
    node=b_field[root,"announce"]
    if (node) tracker_url(node)
    node=b_field[root,"announce-list"]
    if (node) {
        if (b_type[node]!="l") b_fail("invalid tracker tiers")
        for (i=1;i<=b_count[node];i++) {
            tier=b_item[node,i]
            if (b_type[tier]!="l") b_fail("invalid tracker tier")
            for (j=1;j<=b_count[tier];j++) tracker_url(b_item[tier,j])
        }
    }
}
