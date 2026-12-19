[CmdletBinding()]
param([switch]$ScanOnly)

function Get-QtLockKey($Pipe) {
    $sha1 = [Security.Cryptography.SHA1]::Create()
    try {
        $hash = $sha1.ComputeHash([Text.Encoding]::UTF8.GetBytes($Pipe))
        ($Pipe -replace '[^a-z]', '') + [BitConverter]::ToString($hash).Replace('-', '').ToLowerInvariant()
    } finally {
        $sha1.Dispose()
    }
}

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

$identified = 0
$closed = 0
$failed = 0
$base = "\\Sessions\\$sessionId\\BaseNamedObjects\\"
foreach ($process in $processes) {
    $currentPid = $process.Id
    if ($ScanOnly) {
        Write-Host "[*] Found $($process.ProcessName).exe (PID: $currentPid)"
    }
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
        $sectionPrefix = "^\s*[0-9A-Fa-f]+:\s+Section\s+${base}qipc_sharedmemory_"
        $semaphorePrefix = "^\s*[0-9A-Fa-f]+:\s+Semaphore\s+${base}qipc_systemsem_"
        $qtSections = @($output -cmatch $sectionPrefix)
        $qtSemaphores = @($output -cmatch $semaphorePrefix)
        $pairs = 0
        $locks = @(foreach ($pipe in $pipes) {
            $key = Get-QtLockKey $pipe
            $sections = @($qtSections -cmatch "${sectionPrefix}$key\s*$")
            if ($sections.Count -gt 0 -and ($qtSemaphores -cmatch "${semaphorePrefix}$key\s*$")) {
                $pairs++
                $sections
            }
        })
        if ($ScanOnly) {
            Write-Host "[*] PID ${currentPid}: $($pipes.Count) compatible pipe names; $pairs matching Qt lock pairs."
            $pipeHandles = @($output -match '^\s*[0-9A-F]+:\s+File\s+\\Device\\NamedPipe\\').Count
            Write-Host "[*] PID ${currentPid}: $pipeHandles named-pipe handles; $($qtSections.Count) Qt sections; $($qtSemaphores.Count) Qt semaphores."
        }

        # If Handle omitted the name, derive the SingleApplication pipe for
        # the owner of KakaoTalkUI (which may differ from the elevated user).
        # The Windows pipe directory is system-wide; corroborate it with both
        # exact object names in this process, not merely the number of handles.
        if ($pairs -eq 0 -and $qtSections.Count -eq 1 -and $qtSemaphores.Count -eq 1) {
            try {
                $winProcess = Get-CimInstance -ClassName Win32_Process -Filter "ProcessId = $currentPid" -ErrorAction Stop
                $owner = Invoke-CimMethod -InputObject $winProcess -MethodName GetOwner -ErrorAction Stop
                if ($owner.ReturnValue -ne 0 -or -not $owner.User) { throw 'Process owner unavailable' }
                $sha256 = [Security.Cryptography.SHA256]::Create()
                try {
                    $hash = $sha256.ComputeHash([Text.Encoding]::UTF8.GetBytes("SingleApplicationKakaoTalkUI$($owner.User)"))
                    $expectedPipe = [Convert]::ToBase64String($hash).Replace('/', '_')
                } finally {
                    $sha256.Dispose()
                }
                $expectedKey = Get-QtLockKey $expectedPipe
                if ($qtSections[0] -cmatch "${sectionPrefix}$expectedKey\z" -and
                    $qtSemaphores[0] -cmatch "${semaphorePrefix}$expectedKey\z") {
                    # List names only; do not open or connect to any pipe.
                    if ((Get-ChildItem -LiteralPath '\\.\pipe\' -Name -ErrorAction Stop) -ccontains $expectedPipe) {
                        $locks = $qtSections
                        $pairs = 1
                        if ($ScanOnly) {
                            Write-Host "[+] PID ${currentPid}: KakaoTalk Qt lock matched via the Windows pipe directory."
                        }
                    } elseif ($ScanOnly) {
                        Write-Host "[*] PID ${currentPid}: KakaoTalk Qt pair found, but its pipe is not listed by Windows."
                    }
                } elseif ($ScanOnly) {
                    Write-Host "[*] PID ${currentPid}: Qt object names do not match the expected KakaoTalk lock for the process owner."
                }
            } catch {
                Write-Host "[!] Could not check the process owner or Windows pipe directory for PID $currentPid."
            }
        }
        if ($pairs -eq 0) {
            Write-Host "[!] No verified Qt lock for PID $currentPid. Skipping."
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
    $identified++
    if ($ScanOnly) {
        Write-Host "[+] Lock handle: $handle (PID: $currentPid)"
        continue
    }

    $result = & $handleExe -c $handle -p $currentPid -y 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0 -and $result -match '\bclosed\b') {
        $closed++
    } else {
        Write-Host "[!] Could not close lock handle for PID $currentPid (exit $LASTEXITCODE)."
        $failed++
    }
}

Write-Host ""
Write-Host "============================================================"
if ($ScanOnly) {
    Write-Host "  Identified $identified lock handle(s); none closed (scan only)."
    if ($failed -gt 0) { Write-Host "  [!] $failed scan or identification failure(s)." }
} elseif ($failed -gt 0) {
    Write-Host "  [!] Closed $closed lock handle(s); $failed scan or close failure(s)."
} elseif ($closed -gt 0) {
    Write-Host "  [OK] Closed $closed lock handle(s)!"
    Write-Host "  Now run another KakaoTalk instance."
} else {
    Write-Host "  [!] No supported lock handles found."
}
Write-Host "============================================================"
Read-Host "Press Enter to exit"
if ($failed -gt 0 -or $identified -eq 0) { exit 1 }
