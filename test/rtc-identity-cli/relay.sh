set -eu
tracker=$1;owner=$2;clock=$3;relay=$tracker/relay
mkdir "$relay"
dd bs=1 count=68 >"$relay/hello" 2>/dev/null
[ "$(wc -c <"$relay/hello")" -eq 68 ];cat "$relay/hello"
paused=no;piece_bytes=0;held=0
while :;do
 dd bs=1 count=4 >"$relay/header" 2>/dev/null
 size=$(wc -c <"$relay/header");[ "$size" -ne 0 ]||break
 [ "$size" -eq 4 ]
 size=$(od -An -v -tu1 "$relay/header"|awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n+0}')
 [ "$size" -le 1048576 ]
 dd bs=1 count="$size" >"$relay/body" 2>/dev/null
 [ "$(wc -c <"$relay/body")" -eq "$size" ]
 kind=0;[ "$size" -eq 0 ]||kind=$(od -An -N1 -tu1 "$relay/body")
 if [ "$paused" = no ]&&[ "$kind" -eq 7 ];then
  [ "$size" -ge 9 ]
  od -An -N9 -v -tu1 "$relay/body"|awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{for(i=2;i<=5;i++)index_value=index_value*256+b[i];for(i=6;i<=9;i++)offset=offset*256+b[i];print index_value+0,offset+0}' >"$relay/piece"
  read -r piece_index offset <"$relay/piece"
  if [ "$piece_index" != 0 ];then
   cat "$relay/header" "$relay/body" >"$relay/held-$held";held=$((held+1));[ "$held" -le 64 ];continue
  fi
  if [ ! -f "$relay/seen-$offset" ];then : >"$relay/seen-$offset";piece_bytes=$((piece_bytes+size-9));fi
 fi
 cat "$relay/header" "$relay/body"
 if [ "$paused" = no ]&&[ "$piece_bytes" -eq 32768 ];then
  paused=yes;printf '%s\n' "$piece_bytes" >"$tracker/identity-pause"
  # Native clock decoding stays in the shared integer implementation.
  LIB_DIR=${LIB_DIR:?};. "$LIB_DIR/core/clock.sh"
  # The controller bounds verification; the handoff budget starts afterward.
  until [ -f "$tracker/identity-before" ];do kill -0 "$owner";sleep .02;done
  limit=$(($(transport_now "$clock")+30000))
  until [ -f "$tracker/identity-resume" ];do
   kill -0 "$owner";[ "$(transport_now "$clock")" -lt "$limit" ];sleep .02
  done
  index=0
  while [ "$index" -lt "$held" ];do cat "$relay/held-$index";index=$((index+1));done
 fi
done
[ "$paused" = yes ];: >"$tracker/identity-relay-complete"
