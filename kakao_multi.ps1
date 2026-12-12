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

$sessionId = (Get-Process -Id $PID).SessionId
$processes = Get-Process -Name KakaoTalk, KakaoTalkUI -ErrorAction SilentlyContinue |
    Where-Object { $_.SessionId -eq $sessionId }
if (-not $processes) {
    Write-Host "[!] KakaoTalk not running. Run it first!"
    Read-Host "Press Enter to exit"
    exit 1
}

$closed = 0
$failed = 0
$base = "\\Sessions\\$sessionId\\BaseNamedObjects\\"
foreach ($process in $processes) {
    $currentPid = $process.Id
    Write-Host "[*] Found $($process.ProcessName).exe (PID: $currentPid)"
    $output = @(& $handleExe -a -p $currentPid -accepteula 2>&1)
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[!] Handle scan failed for PID $currentPid (exit $LASTEXITCODE). Run as administrator."
        $failed++
        continue
    }

    if ($process.ProcessName -eq 'KakaoTalkUI') {
        # Qt derives the instance key from its named pipe, not a fixed GUID.
        $pipes = @($output | ForEach-Object {
            if ($_ -match '^\s*[0-9A-F]+:\s+File\s+\\Device\\NamedPipe\\([A-Z0-9+/\\_-]{43}=)\s*$') {
                $matches[1].Replace('\', '/')
            }
        } | Sort-Object -Unique -CaseSensitive)
        if ($pipes.Count -ne 1) {
            Write-Host "[!] No unique Qt instance pipe for PID $currentPid. Skipping."
            $failed++
            continue
        }
        $pipe = $pipes[0]
        $sha1 = [Security.Cryptography.SHA1]::Create()
        try {
            $hash = $sha1.ComputeHash([Text.Encoding]::UTF8.GetBytes($pipe))
            $key = ($pipe -replace '[^a-z]', '') + [BitConverter]::ToString($hash).Replace('-', '').ToLowerInvariant()
        } finally {
            $sha1.Dispose()
        }
        $locks = @($output -cmatch "^\s*[0-9A-Fa-f]+:\s+Section\s+${base}qipc_sharedmemory_$key\s*$")
        if ($locks.Count -gt 0 -and -not ($output -cmatch "^\s*[0-9A-Fa-f]+:\s+Semaphore\s+${base}qipc_systemsem_$key\s*$")) {
            Write-Host "[!] No matching Qt semaphore for PID $currentPid. Skipping."
            $failed++
            continue
        }
    } else {
        $locks = @($output -match "^\s*[0-9A-F]+:\s+Semaphore\s+${base}\{97C4DDD9-D36D-48b5-BB47-2C8299BA7D1E\}\s*$")
    }

    if ($locks.Count -eq 0) { continue }
    if ($locks.Count -ne 1 -or $locks[0] -notmatch '^\s*([0-9A-F]+):') {
        Write-Host "[!] Ambiguous lock handles for PID $currentPid. Skipping."
        $failed++
        continue
    }
    $handle = $matches[1]
    Write-Host "[+] Lock handle: $handle (PID: $currentPid)"
    $result = & $handleExe -c $handle -p $currentPid -y 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0 -and $result -match '\bclosed\b') {
        Write-Host "    [OK] Closed!"
        $closed++
    } else {
        Write-Host "    [FAIL] Could not close lock handle (exit $LASTEXITCODE)."
        $failed++
    }
}

Write-Host ""
Write-Host "============================================================"
if ($failed -gt 0) {
    Write-Host "  [!] Closed $closed lock handle(s); $failed scan or close failure(s)."
} elseif ($closed -gt 0) {
    Write-Host "  [OK] Closed $closed lock handle(s)!"
    Write-Host "  Now run another KakaoTalk instance."
} else {
    Write-Host "  [!] No supported lock handles found."
}
Write-Host "============================================================"
Read-Host "Press Enter to exit"
if ($failed -gt 0 -or $closed -eq 0) { exit 1 }
