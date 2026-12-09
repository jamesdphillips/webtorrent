# The producer owns a newly created, empty output directory. Call seal last.
snapshot_init() (
 source=$(CDPATH= cd -P -- "$1"&&pwd)||exit 1
 out=$(CDPATH= cd -P -- "$2"&&pwd)||exit 1
 lf='
';cr=$(printf '\r')
 case $source$out in *"$lf"*|*"$cr"*) exit 1;;esac
 case $out/ in "$source/"*) printf 'Fixture output must be outside the project.\n' >&2;exit 1;;esac
 entries=$(find "$out" ! -path "$out" -print)||exit 1
 [ -z "$entries" ]||exit 1
 umask 077
 tmp=$(mktemp -d "$out/.snapshot.XXXXXXXX")||exit 1
 trap 'rm -rf "$tmp"' 0
 implementation_roots "$source" >"$tmp/dirs"||exit 1
 implementation "$source" "$tmp/before"||exit 1
 mkdir "$tmp/project"||exit 1
 set -- lib src bin script
 [ ! -d "$source/data" ]||set -- "$@" data
 for name do cp -RL "$source/$name" "$tmp/project/$name"||exit 1;done
 implementation "$source" "$tmp/after"||exit 1
 implementation "$tmp/project" "$tmp/copied"||exit 1
 cmp -s "$tmp/before" "$tmp/after"&&cmp -s "$tmp/before" "$tmp/copied"||{
  printf 'Source changed during preparation; discard this fixture.\n' >&2;exit 1;
 }
 mv "$tmp/project" "$out/project"&&mv "$tmp/before" "$out/implementation.sha256"&&
  mv "$tmp/dirs" "$out/implementation.dirs"||exit 1
 if [ -d "$source/../shcc-cli" ];then
  compiler=$(CDPATH= cd -P -- "$source/../shcc-cli"&&pwd)||exit 1
  ln -s "$compiler" "$out/shcc-cli"||exit 1
 fi
 printf '%s\n' "$source" >"$out/source-path"||exit 1
 git -C "$source" rev-parse HEAD >"$out/source.revision" 2>/dev/null||: >"$out/source.revision"
 git -C "$source" status --porcelain >"$out/source.dirty" 2>/dev/null||: >"$out/source.dirty"
 sum=$(shasum -a 256 "$out/implementation.sha256")||exit 1
 printf '%s\n' "${sum%% *}" >"$out/source.hash"
)
snapshot_seal() (
 base=$(CDPATH= cd -P -- "$1"&&pwd)||exit 1
 [ -f "$base/prepared-ready" ]||exit 1
 fixture_manifest "$base" "$base/fixture.sha256"&&snapshot_check "$base"
)
