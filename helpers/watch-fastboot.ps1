$fastboot = "C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools\fastboot.exe"
$end = (Get-Date).AddSeconds(60)
$last = ""

Write-Host "Watching for Android/Xiaomi/Qualcomm USB devices for 60 seconds..."
Write-Host "Put the phone in fastboot, then plug it in now."

while ((Get-Date) -lt $end) {
    $snapshot = Get-PnpDevice -PresentOnly |
        Where-Object {
            $_.FriendlyName -match 'POCO|Android|Xiaomi|Fastboot|Bootloader|Qualcomm|QUSB' -or
            $_.InstanceId -match 'VID_18D1|VID_2717|VID_05C6'
        } |
        Select-Object Status, Class, FriendlyName, InstanceId, Problem |
        Format-Table -AutoSize | Out-String

    if ($snapshot -ne $last) {
        Write-Host ""
        Write-Host "==== $(Get-Date -Format 'HH:mm:ss') ===="
        $snapshot.TrimEnd()
        Write-Host "`nfastboot devices:"
        & $fastboot devices
        $last = $snapshot
    }

    Start-Sleep -Milliseconds 750
}
