function b_quote(node,    i,c,text) {
    if (b_type[node]!="s") b_fail("expected text")
    if (!utf8_valid(b_bytes,b_at[node],b_length[node])) b_fail("invalid UTF-8 text")
    text="\""
    for (i=0; i<b_length[node]; i++) {
        c=b_bytes[b_at[node]+i]
        if (c==34 || c==92) text=text "\\" sprintf("%c",c)
        else if (c<32) text=text sprintf("\\u%04x",c)
        else text=text sprintf("%c",c)
    }
    return text "\""
}
function b_json(node,    i,text,separator) {
    if (!node) return "null"
    if (b_type[node]=="s") return b_quote(node)
    if (b_type[node]=="i") return b_value[node]
    text=(b_type[node]=="d" ? "{" : "[")
    for (i=1; i<=b_count[node]; i++) {
        text=text separator; separator=","
        if (b_type[node]=="d") text=text b_quote(b_key[node,i]) ":"
        text=text b_json(b_item[node,i])
    }
    return text (b_type[node]=="d" ? "}" : "]")
}
function b_uint(node,    value) {
    value=b_value[node]
    if (b_type[node]!="i" || value!~/^[0-9]+$/ || value+0>9007199254740991)
        b_fail("length must be an exact nonnegative integer")
    return value+0
}
