chcp 65001 | Out-Null
$host.UI.RawUI.WindowTitle = "KakaoTalk Multi-Instance"

Write-Host "============================================================"
Write-Host "  KakaoTalk Multi-Instance Tool"
Write-Host "============================================================"
Write-Host ""

$handleExe = Join-Path $PSScriptRoot "handle64.exe"

if (-not (Test-Path $handleExe)) {
    Write-Host "[ERROR] handle64.exe not found!"
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host "[*] Scanning KakaoTalk lock handles..."
Write-Host ""

$output = & $handleExe -a -p KakaoTalk.exe -accepteula 2>&1 | Out-String

if ($output -notmatch "KakaoTalk\.exe\s+pid:") {
    Write-Host "[!] KakaoTalk not running. Run it first!"
    Read-Host "Press Enter to exit"
    exit 1
}

$currentPid = ""
$closed = 0

foreach ($line in $output -split "`r?`n") {
    if ($line -match "KakaoTalk\.exe\s+pid:\s*(\d+)") {
        $currentPid = $matches[1]
        Write-Host "[*] Found PID: $currentPid"
    }
    
    # 멀티 인스턴스 잠금용 Semaphore만 찾기
    if ($line -match "97C4DDD9-D36D-48b5-BB47-2C8299BA7D1E" -and $line -match "^\s*([0-9A-Fa-f]+):") {
        $handle = $matches[1]
        Write-Host "[+] Lock Semaphore: $handle (PID: $currentPid)"
        
        $result = & $handleExe -c $handle -p $currentPid -y 2>&1 | Out-String
        if ($result -match "closed") {
            Write-Host "    [OK] Closed!"
            $closed++
        } else {
            Write-Host "    [FAIL]"
        }
    }
}

Write-Host ""
Write-Host "============================================================"
if ($closed -gt 0) {
    Write-Host "  [OK] Closed $closed lock handle(s)!"
    Write-Host "  Now run another KakaoTalk instance."
} else {
    Write-Host "  [!] No lock handles found."
}
Write-Host "============================================================"
Read-Host "Press Enter to exit"
