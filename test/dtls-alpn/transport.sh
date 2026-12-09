wait_bytes(){
 wanted_file=$1;wanted_size=$2;tries=0
 until [ -f "$wanted_file" ]&&[ "$(wc -c <"$wanted_file")" -ge "$wanted_size" ];do
  kill -0 "$native";kill -0 "$client"
  tries=$((tries+1));[ "$tries" -lt 200 ];sleep .05
 done
}
wait_failed(){
 tries=0
 while kill -0 "$native" 2>/dev/null;do
  [ ! -s "$dir/native.out" ]
  tries=$((tries+1));[ "$tries" -lt 1400 ];sleep .05
 done
}
alpn_port(){
 tries=0
 while :;do
  /usr/sbin/lsof -nP -a -p "$socket_pid" -iUDP -Fn >"$dir/socket" 2>/dev/null||:
  port=$(awk '/^n/{sub(/^.*:/,"");if($0~/^[0-9]+$/&&$0>0&&$0<=65535)print;exit}' "$dir/socket")
  [ -z "$port" ]||return 0
  kill -0 "$socket_pid"
  tries=$((tries+1));[ "$tries" -lt 100 ];sleep .05
 done
}
