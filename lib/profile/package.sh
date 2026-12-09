. "$LIB_DIR/core/work.sh"
profile_size() {
 find "$1/src" "$1/lib" -type f ! -name AGENTS.md -exec sh -c '
  for file do
   size=$(wc -c <"$file")||exit 1
   kind=s
   case $file in *.c)kind=c;;*.h|*.hh|*.hpp|*.hxx|*.H|*.d.ts|*.d.mts|*.d.cts|*.pyi|*.mli)kind=i;;esac
   printf "%s %s\n" "$kind" "$size"
  done' sh {} + >"$work/sizes"||return 1
 awk -v cap="$2" '
 {if($1=="c"){c+=$2;$1="s"}sum[$1]+=$2;if($2>4096)bad=1}
 END{if(bad||c>=8192||sum["s"]>cap||sum["i"]>589824)exit 1;print sum["s"]+0,sum["i"]+0}' "$work/sizes"
}
profile_make() (
 set -eu
 profile=$1;output=$2
 origin=$(CDPATH= cd "$LIB_DIR/.."&&pwd)||exit 1
 LIB_DIR=$origin/lib
 case $output in /*);;*)output=$PWD/$output;;esac
 [ ! -e "$output" ]&&[ ! -L "$output" ]||exit 1
 case $profile in bare|default|full)config=$origin/data/profiles/$profile;;*)config=$profile;;esac
 [ -f "$config" ]||exit 1
 work_open webtorrent-profile
 awk -f "$LIB_DIR/profile/select.awk" "$origin/data/modules" "$config" >"$work/selected"||exit 1
 stage=$(mktemp -d "${output%/*}/.webtorrent-profile.XXXXXXXX")||exit 1
 tree=$stage/project
 for dir in bin script src lib data/native;do mkdir -p "$tree/$dir"||exit 1;done
 while read -r module;do
  [ -d "$LIB_DIR/$module" ]&&[ ! -L "$LIB_DIR/$module" ]||exit 1
  find "$LIB_DIR/$module" ! -type f ! -type d -print >"$work/special"||exit 1
  [ ! -s "$work/special" ]||exit 1
  cp -R "$LIB_DIR/$module" "$tree/lib/$module"||exit 1
 done <"$work/selected"
 set -- bin/webtorrent src/cli.sh src/webtorrent.sh
 for verb in download info seed;do set -- "$@" script/$verb-webtorrent src/$verb-webtorrent.sh;done
 for file do cp "$origin/$file" "$tree/$file"||exit 1;done
 cp "$work/selected" "$tree/data/modules"||exit 1
 cap=589824;[ "$profile" != default ]||cap=524288
 profile_size "$tree" "$cap" >"$tree/data/size"||exit 1
 ln -s "$LIB_DIR/../../shcc-cli" "$stage/shcc-cli"||exit 1
 LIB_DIR=$tree/lib
 for target in datagram transport;do
  [ "$target" != transport ]||[ -d "$LIB_DIR/rtc" ]||[ -d "$LIB_DIR/ws" ]||continue
  . "$LIB_DIR/native/build-$target.sh"
  "build_$target" "$tree/data/native/$target"||exit 1
 done
 . "$LIB_DIR/native/cache-key.sh"
 source=$(native_source_key portable)||exit 1
 minimum=$(sw_vers -productVersion)||exit 1
 platform=$(uname -sm)||exit 1
 for binary in "$tree/data/native/"*;do
  hash=$(native_digest "$binary")||exit 1
  printf '%s %s %s %s\n' "$source" "$minimum" "$platform" "$hash" >"$binary.meta"||exit 1
 done
 tar -cf "$stage/package.tar" -C "$tree" .||exit 1
 link "$stage/package.tar" "$output"
)
