# Publish only after this owned listener holds its OS-assigned port.
test_listen_port() {
    listen_pid=$1;listen_output=$2;listen_tries=0
    while :;do
        listen_port=$(/usr/sbin/lsof -nP -a -p "$listen_pid" -iTCP -sTCP:LISTEN -Fn 2>/dev/null |
            awk '/^n/{sub(/^.*:/,"");if($0~/^[0-9]+$/&&$0>0&&$0<=65535){print;exit}}')
        [ -z "$listen_port" ] || break
        kill -0 "$listen_pid" 2>/dev/null || return 1
        listen_tries=$((listen_tries+1));[ "$listen_tries" -lt 200 ] || return 1;sleep .01
    done
    printf '%s\n' "$listen_port" >"$listen_output.next" && mv "$listen_output.next" "$listen_output"
}
test_wait_port() {
    listen_tries=0
    until [ -s "$2" ];do
        kill -0 "$1" 2>/dev/null || return 1
        listen_tries=$((listen_tries+1));[ "$listen_tries" -lt 400 ] || return 1;sleep .01
    done
    read -r listen_port <"$2"
    case $listen_port in ''|*[!0-9]*) return 1;;esac
    [ "$listen_port" -gt 0 ] && [ "$listen_port" -le 65535 ] || return 1
    printf '%s\n' "$listen_port"
}
# The nc test adapter owns a native UDP socket below its uTP stream root.
test_utp_port() {
    listen_pid=$1;listen_output=$2;listen_tries=0
    listen_root=$UTP_TEST_ROOT/stream-$listen_pid
    until [ -f "$listen_root/ready" ];do
        kill -0 "$listen_pid" 2>/dev/null || return 1
        listen_tries=$((listen_tries+1));[ "$listen_tries" -lt 400 ] || return 1;sleep .01
    done
    [ "$(wc -c <"$listen_root/socket/local")" -eq 28 ] || return 1
    listen_port=$(od -An -j2 -N2 -tu1 "$listen_root/socket/local" |
        awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{if(n!=2)exit 1;print b[1]*256+b[2]}') || return 1
    [ "$listen_port" -gt 0 ] && [ "$listen_port" -le 65535 ] || return 1
    printf '%s\n' "$listen_port" >"$listen_output.next" && mv "$listen_output.next" "$listen_output"
}
