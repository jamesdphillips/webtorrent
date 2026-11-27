rtc_failure_snapshot() (
 snapshot_source=$1;snapshot_target=$2
 [ -d "$snapshot_source" ]||exit 0
 mkdir -p "$snapshot_target"||exit 1
 cd "$snapshot_source"||exit 1
 find . -type f -print|while IFS= read -r snapshot_file;do
  mkdir -p "$snapshot_target/${snapshot_file%/*}"||exit 1
  cp -p "$snapshot_file" "$snapshot_target/$snapshot_file" 2>/dev/null||:
 done
)
