. ./test/stun-fixture.sh
for vector in 1 2 3;do
    sed -n "${vector}p" "$work/vectors" | awk '{for(i=2;i<=NF;i++)printf "%s ",$i;print ""}' > "$work/bytes"
    if [ "$vector" -eq 1 ];then
        ice_check_awk -v kind=request -v local_ufrag=evtj -v remote_ufrag=h6vY \
            -f test/ice-check/inspect.awk "$work/bytes" > "$work/fields"
        grep '^controlled 932ff9b151263b36 1845494271 0 b7e7a701bc34d686fa87dfae h6vY$' "$work/fields" >/dev/null
    else
        ice_check_awk -v transaction=b7e7a701bc34d686fa87dfae \
            -f test/ice-check/inspect.awk "$work/bytes" > "$work/fields"
        if [ "$vector" -eq 2 ];then grep '^0 4 c0000201 32853$' "$work/fields" >/dev/null
        else grep '^0 6 20010db8123456780011223344556677 32853$' "$work/fields" >/dev/null;fi
    fi
done
printf 'PASS: published RFC 5769 credentials, ICE role/priority and IPv4/IPv6 mapped-address fields\n'
