awk 'BEGIN{printf "%4097s",""}' >"$publisher/lib/sample/oversize.sh"
profile_reject "$custom";rm "$publisher/lib/sample/oversize.sh"
bare=$profiles_root/consumers/dash\ bare
read -r source_bytes interface_bytes <"$bare/data/size"
sample_bytes=$(wc -c <"$publisher/lib/sample/value")
profile_max=$(sed -n 's/^source_total_max=//p' "$original/test/check-project-quotas.sh")
c_bytes=$(find "$bare/lib" "$bare/src" -type f -name '*.c' -exec wc -c {} \;|awk '{n+=$1}END{print n+0}')
profile_padding "$((8192-c_bytes))" c;profile_reject "$custom";profile_unpad
profile_padding "$((profile_max+1-source_bytes-sample_bytes))" sh;profile_reject "$custom";profile_unpad
profile_padding "$((profile_max+1-interface_bytes))" h;profile_reject "$custom";profile_unpad
cp "$publisher/data/profiles/default" "$profiles_root/default-profile"
printf 'sample\n' >>"$publisher/data/profiles/default"
read -r source_bytes interface_bytes <"$profiles_root/consumers/dash default/data/size"
profile_padding "$((524289-source_bytes-sample_bytes))" sh;profile_reject default;profile_unpad
cp "$profiles_root/default-profile" "$publisher/data/profiles/default"
