END {
 if(b_bytes[1]!=20 || b_bytes[2]!=0)exit 1
 b_pos=3;r=b_parse(0);m=b_field[r,"m"]
 if(b_pos!=b_size+1 || b_type[r]!="d" || b_uint(b_field[m,"ut_pex"])!=2)exit 1
}
