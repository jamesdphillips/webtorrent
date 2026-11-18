# Decode od decimal bytes; retain spans so hashes use the original encoding.
function b_fail(message) {
    print "webtorrent: invalid torrent: " message > "/dev/stderr"
    exit 1
}
function b_take() {
    if (b_pos > b_size) b_fail("truncated value")
    return b_bytes[b_pos++]
}
function b_text(node,    i,text) {
    for (i=0; i<b_length[node]; i++) {
        if (!b_bytes[b_at[node]+i]) b_fail("zero byte in text")
        text=text sprintf("%c",b_bytes[b_at[node]+i])
    }
    return text
}
function b_hex(node,    i,text) {
    for (i=0; i<b_length[node]; i++)
        text=text sprintf("%02x",b_bytes[b_at[node]+i])
    return text
}
function b_parse(depth,    node,c,n,digits,first,key,key_hex,previous,value) {
    if (depth>64) b_fail("nesting exceeds 64 levels")
    node=++b_nodes; b_start[node]=b_pos
    c=b_take()
    if (c>=48 && c<=57) {
        b_type[node]="s"; first=c; n=c-48; digits=1
        while ((c=b_take())!=58) {
            if (c<48 || c>57) b_fail("bad string length")
            n=n*10+c-48; digits++
            if (n>b_size) b_fail("string exceeds input")
        }
        if (first==48 && digits>1) b_fail("leading zero in string length")
        if (n>b_size-b_pos+1) b_fail("truncated string")
        b_at[node]=b_pos; b_length[node]=n; b_pos+=n
    } else if (c==105) {
        b_type[node]="i"; value=""
        while ((c=b_take())!=101) {
            if (c!=45 && (c<48 || c>57)) b_fail("bad integer")
            value=value sprintf("%c",c)
        }
        if (value!~/^(0|-?[1-9][0-9]*)$/) b_fail("noncanonical integer")
        b_value[node]=value
    } else if (c==100 || c==108) {
        b_type[node]=(c==100 ? "d" : "l")
        n=0; previous=""
        while (b_bytes[b_pos]!=101) {
            key=0
            if (c==100) {
                key=b_parse(depth+1)
                if (b_type[key]!="s") b_fail("dictionary key is not a string")
                key_hex=b_hex(key)
                # DHT accepts unsorted keys; repeated keys never pass.
                if ((n && !b_unordered && "x" key_hex <= "x" previous) || b_seen[node,key_hex]++)
                    b_fail("unsorted or duplicate key")
                previous=key_hex
            }
            value=b_parse(depth+1)
            b_item[node,++n]=value
            if (key) {
                b_key[node,n]=key
                if (key_hex!~/^(..)*00/) b_field[node,b_text(key)]=value
            }
        }
        b_take(); b_count[node]=n
    } else b_fail("unknown value type")
    b_end[node]=b_pos-1
    return node
}
BEGIN { b_pos=1 }
{ for (b_i=1; b_i<=NF; b_i++) b_bytes[++b_size]=$b_i+0 }
