function safe_part(node,    text,i,c) {
    b_quote(node)
    text=b_text(node)
    if (text=="" || text=="." || text=="..") b_fail("unsafe path component")
    for (i=0;i<b_length[node];i++) {
        c=b_bytes[b_at[node]+i]
        if (c<32 || c==127 || c==47 || c==92) b_fail("unsafe path component")
    }
    return text
}
function url_part(node,    i,c,text) {
    for (i=0;i<b_length[node];i++) {
        c=b_bytes[b_at[node]+i]
        if ((c>=65 && c<=90) || (c>=97 && c<=122) || (c>=48 && c<=57) || c==45 || c==46 || c==95 || c==126)
            text=text sprintf("%c",c)
        else text=text sprintf("%%%02X",c)
    }
    return text
}
function download_plan(    j,k,node,part,path,suffix,seed,seeds,n,old) {
    tracker_plan()
    safe_part(name)
    print b_text(name) > (plan_dir "/name")
    printf "%.0f\n",piece_length > (plan_dir "/piece-length")
    print (files_node ? "yes" : "no") > (plan_dir "/multi")
    for (j=0;j<b_length[pieces];j++) {
        printf "%02x",b_bytes[b_at[pieces]+j] > (plan_dir "/hashes")
        if (j%20==19) printf "\n" > (plan_dir "/hashes")
    }
    # Create an empty hash list for empty torrents too.
    printf "%s","" > (plan_dir "/hashes")
    for (j=1;j<=num_files;j++) {
        path=""; suffix=url_part(name)
        if (files_node) {
            node=b_field[b_item[files_node,j],"path"]
            for (k=1;k<=b_count[node];k++) {
                part=b_item[node,k]
                path=path (k>1 ? "/" : "") safe_part(part)
                suffix=suffix "/" url_part(part)
            }
            file_size=b_uint(b_field[b_item[files_node,j],"length"])
        } else { path=b_text(name); file_size=total }
        for (old in paths)
            if (path==old || index(path,old "/")==1 || index(old,path "/")==1)
                b_fail("colliding file paths")
        paths[path]=1
        printf "%d\t%.0f\t%s\t%s\n",j,file_size,path,suffix > (plan_dir "/files")
    }
    seeds=b_field[root,"url-list"]
    n=(b_type[seeds]=="l" ? b_count[seeds] : (seeds ? 1 : 0))
    printf "%s","" > (plan_dir "/seeds")
    for (j=1;j<=n;j++) {
        node=(b_type[seeds]=="l" ? b_item[seeds,j] : seeds)
        b_quote(node); seed=b_text(node)
        if (seed~/^https?:\/\// && seed!~/[[:cntrl:][:space:]]/)
            print seed > (plan_dir "/seeds")
    }
}
