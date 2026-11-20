interop_start() {
    [ "$(plutil -extract CFBundleGetInfoString raw -o - "$app/Contents/Info.plist")" = "$expected_version" ] || return 1
    mkdir "$app_root/$1"
    TRANSMISSION_HOME="$app_root/$1" "$app_binary" \
        -RPC NO -AutoImport NO -DHTGlobal NO -PEXGlobal NO -LocalPeerDiscoveryGlobal NO -NatTraversal NO \
        -DoneScriptEnabled NO -BlocklistNew NO -BlocklistAutoUpdate NO \
        -UTPGlobal YES -BindAddressIPv4 "$3" -BindAddressIPv6 ::1 -BindPort "$app_port" -RandomPort NO \
        -DownloadFolder "$2" -DownloadLocationConstant YES -DownloadAsk NO -DownloadAskManual NO -DownloadAskMulti NO \
        -AutoStartDownload YES -WarningLegal NO -WarningDonate NO -WarningDuplicate NO -CheckQuit NO -CheckQuitDownloading NO \
        -CheckUpload NO -CheckDownload NO -RatioCheck NO -IdleLimitCheck NO -SpeedLimit NO -SpeedLimitAuto NO \
        -Queue NO -QueueSeed NO -SUEnableAutomaticChecks NO -SUAutomaticallyUpdate NO \
        -EncryptionRequire NO -EncryptionPrefer NO -DeleteOriginalTorrent NO -UseIncompleteDownloadFolder NO \
        -RemoveWhenFinishSeeding NO -PlayDownloadSound NO -PlaySeedingSound NO -DisplayNotifications NO \
        < /dev/null > "$app_root/app.log" 2>&1 & app_pid=$!
    printf '%s\n' "$app_pid" > "$app_root/app-pid"
    tries=0
    until /usr/sbin/lsof -nP -a -p "$app_pid" "-iUDP:$app_port" > "$app_root/socket.log" 2>&1;do
        tries=$((tries+1));[ "$tries" -lt 100 ] && kill -0 "$app_pid" 2>/dev/null || { cat "$app_root/app.log" >&2;return 1; };sleep .1
    done
    # Socket readiness precedes Launch Services registration.
    sleep 3
    kill -0 "$app_pid" 2>/dev/null || return 1
    tries=0
    until open -a "$app" "$4";do
        tries=$((tries+1));[ "$tries" -lt 3 ] && kill -0 "$app_pid" 2>/dev/null || return 1;sleep 1
    done
    sleep 3
    kill -0 "$app_pid" 2>/dev/null
}
