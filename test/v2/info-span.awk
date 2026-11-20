END{
    root=b_parse(0);info=b_field[root,"info"]
    for(i=b_start[info];i<=b_end[info];i++)printf "%c",b_bytes[i]
}
