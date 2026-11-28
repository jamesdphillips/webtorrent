native_build_open() {
	[ "$#" -eq 1 ]&&[ -n "$1" ]||exit 1
	case $1 in /*) output=$1 ;; *) output=$PWD/$1 ;; esac
	[ ! -d "$output" ]||{ printf 'Output must be a file.\n' >&2; exit 1; }
	. "$LIB_DIR/core/work.sh"
	work_open webtorrent-native-build
	native_output_stage=
	trap '[ -z "$native_output_stage" ] || rm -f "$native_output_stage";work_close' 0
	. "$LIB_DIR/native/c-source.sh"
}
native_build() {
 native_target=$1;shift
 case $native_target in
 datagram) native_files='datagram os-io';;
 transport) native_files='os-io os-block dtls-verify dtls-client';;
 *) exit 1;;esac
 native_build_open "$@"
 . "$LIB_DIR/native/cache.sh"
 native_bundle=$LIB_DIR/../data/native/$native_target
 if [ -e "$native_bundle" ]||[ -L "$native_bundle" ]||[ -e "$native_bundle.meta" ]||[ -L "$native_bundle.meta" ];then
  . "$LIB_DIR/native/prebuilt.sh"
  if native_prebuilt_hit;then native_cache_copy;return;fi
  [ -x "$LIB_DIR/../../shcc-cli/bin/cc" ]||{
   printf 'webtorrent: incompatible or damaged native prebuilt; reinstall for this OS or provide shcc\n' >&2;exit 1;
  }
 fi
 native_cache_open "$native_target"||exit 1
 if native_cache_hit;then native_cache_copy;return;fi
 [ -n "$native_compiler" ]||{ printf 'webtorrent: initial native build needs the sibling shcc compiler\n' >&2;exit 1; }
 set --
 for file in $native_files;do
  c_source "$LIB_DIR/native/$file.c" >"$work/$file.c"||exit 1
  set -- "$@" "$work/$file.c"
 done
 if [ "$native_target" = transport ];then
  sdk=$(xcrun --show-sdk-path)||exit 1
  for framework in Security Network CoreFoundation;do
   ln -s "$sdk/System/Library/Frameworks/$framework.framework/$framework.tbd" "$work/lib$framework.tbd"||exit 1
  done
  set -- "$@" -L "$work" -lSecurity -lNetwork -lCoreFoundation
 else set -- "$@" -lc;fi
 "$LIB_DIR/../../shcc-cli/bin/cc" -native "$@" -o "$work/$native_target"||exit 1
 native_cache_publish "$work/$native_target"&&native_cache_copy||exit 1
}
