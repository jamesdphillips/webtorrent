set -eu
LC_ALL=C;export LC_ALL
LIB_DIR=$PWD/lib
. "$LIB_DIR/utp/listener.sh"
utp_pool_application() { exec cat; }
pool=$1;udp_binary=$2
mkdir "$pool"
printf 'TCP listener descriptor\n' > "$pool/fd3"
exec 3<"$pool/fd3"
fd_checked=no
udp_pid=;udp_reader=;native_guard=
pool_close() {
    stop_children "$native_guard"
    utp_pool_close
    udp_close
}
trap pool_close 0
trap 'exit 143' INT HUP TERM
udp_open "$pool/socket" 0
(exec 7>&- 8<&-;watch_parent "$$" "$udp_pid") & native_guard=$!
printf '%s\n' "$udp_pid" "$native_guard" > "$pool/native-pids"
utp_pool_open "$pool/connections"
cp "$udp_dir/local" "$pool/local"
: > "$pool/ready"
while :;do
    utp_pool_poll
    set -- "$pool"/connections/slots/*
    if [ -f "$pool/simultaneous" ] && [ ! -d "$1" ];then : > "$pool/drained";fi
    batch=0;delay=25
    while [ "$batch" -lt 16 ];do
    udp_timeout "$delay"
    result=0;udp_receive || result=$?
    if [ "$result" -eq 2 ];then break;fi
    [ "$result" -eq 0 ]
    utp_pool_packet || :
    set -- "$pool"/connections/slots/*
    if [ "$#" -ge 2 ];then
        : > "$pool/simultaneous"
        if [ "$fd_checked" = no ];then
            IFS= read -r sentinel <&3
            [ "$sentinel" = 'TCP listener descriptor' ]
            : > "$pool/fd3-preserved";fd_checked=yes
        fi
    fi
    batch=$((batch+1));delay=0
    done
done
