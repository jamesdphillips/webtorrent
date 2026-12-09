printf preserved >"$artifacts/existing.tar"
if dash "$publisher/script/package-profile" bare "$artifacts/existing.tar";then exit 1;fi
[ "$(cat "$artifacts/existing.tar")" = preserved ]
ln -s existing.tar "$artifacts/existing-link.tar"
if dash "$publisher/script/package-profile" bare "$artifacts/existing-link.tar";then exit 1;fi
[ "$(readlink "$artifacts/existing-link.tar")" = existing.tar ]
mkdir "$artifacts/existing-dir.tar"
if dash "$publisher/script/package-profile" bare "$artifacts/existing-dir.tar";then exit 1;fi
[ -z "$(ls -A "$artifacts/existing-dir.tar")" ]
cat >"$profiles_root/shims/link" <<'RACE'
#!/bin/sh
case $PROFILE_RACE in
 file)printf raced >"$2";;
 directory)mkdir "$2";;
 symlink)ln -s "$PROFILE_RACE_TARGET" "$2";;
 fail)exit 75;;
esac
exec /bin/link "$@"
RACE
chmod +x "$profiles_root/shims/link"
for mode in file directory symlink fail;do
 output=$artifacts/race-$mode.tar
 if PATH=$profiles_root/shims:$original_path PROFILE_RACE=$mode PROFILE_RACE_TARGET=$artifacts/existing.tar dash "$publisher/script/package-profile" bare "$output" >"$profiles_root/race.out" 2>"$profiles_root/race.error";then exit 1;fi
 case $mode in
  file)[ "$(cat "$output")" = raced ];;
  directory)[ -d "$output" ]&&[ -z "$(ls -A "$output")" ];;
  symlink)[ "$(readlink "$output")" = "$artifacts/existing.tar" ]&&[ "$(cat "$output")" = preserved ];;
  fail)[ ! -e "$output" ];;
 esac
done
rm "$profiles_root/shims/link"
for command in cp tar;do
 printf '#!/bin/sh\nexit 74\n' >"$profiles_root/shims/$command";chmod +x "$profiles_root/shims/$command"
 if PATH=$profiles_root/shims:$original_path dash "$publisher/script/package-profile" bare "$artifacts/io-failure.tar" >"$profiles_root/io.out" 2>"$profiles_root/io.error";then exit 1;fi
 [ ! -e "$artifacts/io-failure.tar" ];rm "$profiles_root/shims/$command"
done
mkdir -p "$profiles_root/failure/shcc-cli/bin" "$profiles_root/failure/shcc-cli/src" "$profiles_root/failure/shcc-cli/lib" "$profiles_root/failure/shcc-cli/include"
cp -R "$publisher" "$profiles_root/failure/project"
cat >"$profiles_root/failure/shcc-cli/bin/cc" <<'FAIL'
#!/bin/sh
printf invoked >"$PROFILE_COMPILER_CALLED"
exit 76
FAIL
chmod +x "$profiles_root/failure/shcc-cli/bin/cc"
if PROFILE_COMPILER_CALLED=$profiles_root/compiler-called dash "$profiles_root/failure/project/script/package-profile" bare "$artifacts/compiler-failure.tar" >"$profiles_root/compiler.out" 2>"$profiles_root/compiler.error";then exit 1;fi
[ -s "$profiles_root/compiler-called" ]&&[ ! -e "$artifacts/compiler-failure.tar" ]
[ -z "$(find "$artifacts" -name '.webtorrent-profile.*' -print)" ]
