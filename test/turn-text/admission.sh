serial=0
# Each value is malformed UTF8 or a forbidden C0/DEL/C1 control.
for bad in '' 00 0a 7f c285 80 c0af eda080 f4908080 e282;do
 credentials "$bad" 70617373;reject_init
 credentials 75736572 "$bad";reject_init
done
credentials 75736572 70617373
repeat "$work/config/username" 509 u;reject_init
credentials 75736572 70617373
repeat "$work/config/password" 2048 p;reject_init
[ "$(wc -c <"$turn_dir/password")" -le 764 ]
credentials 75736572 70617373
repeat "$work/config/password" 764 p;reject_init
# Valid prepared NFC Unicode, exact byte preservation, no human normalization.
credentials 75c3a9 70c3b1
cp "$work/config/username" "$work/user-expected"
cp "$work/config/password" "$work/pass-expected"
turn_client_init "$work/good" "$work/server" "$work/config"
cmp "$turn_credentials/username" "$work/user-expected"
cmp "$turn_credentials/password" "$work/pass-expected"
[ "$turn_credentials" = "$turn_dir" ]
credentials 80 0a
cmp "$turn_credentials/username" "$work/user-expected"
cmp "$turn_credentials/password" "$work/pass-expected"
# Exact supported local byte bounds still accept the upper endpoints.
repeat "$work/config/username" 508 u;repeat "$work/config/password" 763 p
turn_client_init "$work/bounds" "$work/server" "$work/config"
[ "$(wc -c <"$turn_credentials/username")" -eq 508 ]
[ "$(wc -c <"$turn_credentials/password")" -eq 763 ]
[ ! -s "$work/hash-calls" ]
