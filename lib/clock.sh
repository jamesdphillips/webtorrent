# Milliseconds from the native pipe's OS clock mode.
transport_now() {
    "$1" | od -An -v -tu1 | awk '{ for (i=1; i<=NF; i++) b[++n]=$i }
    END {
        if (n!=8) exit 1
        for (i=8; i>=1; i--) ns=ns*256+b[i]
        if (ns<=0) exit 1
        printf "%.0f\n",int(ns/1000000)
    }'
}
