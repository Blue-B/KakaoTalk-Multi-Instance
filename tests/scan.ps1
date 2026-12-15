$ErrorActionPreference = 'Stop'
$scriptPath = [IO.Path]::Combine($PSScriptRoot, '..', 'kakao_multi.ps1')
$pipe = '62f2apOa0e2FBgpFMySMKU9Lgsue6NznpfmLPvbqOZY='
$key = 'fapOaeFBgpFMySMKULgsueNznpfmLPvbqOZY4c9a5ec078a803a223051d02611573e7ce1ebb65'
$other = 'nMZWdeuEGf8MaszgTaedN3LXMBLPH2w1KI2ZfaIO\Mo='
$otherKey = 'nMZWdeuEGfMaszgTaedNLXMBLPHwKIZfaIOMo4f377cfbc49fb4ef22fa43b5078d3ed2441a2767'
$base = '\Sessions\1\BaseNamedObjects\'
$pipeLine = "  F0: File          \Device\NamedPipe\$pipe"
$otherPipeLine = "  3C0: File          \Device\NamedPipe\$other"
$section = "  E4: Section       ${base}qipc_sharedmemory_$key"
$sem = "  E0: Semaphore     ${base}qipc_systemsem_$key"
$normal = @($pipeLine, $section, $sem)
$otherObjects = @($otherPipeLine, "  3D8: Section       ${base}qipc_sharedmemory_$otherKey", "  34C: Semaphore     ${base}qipc_systemsem_$otherKey")
$legacy = "  678: Semaphore     ${base}{97C4DDD9-D36D-48b5-BB47-2C8299BA7D1E}"

function chcp {}
function Read-Host {}
function Join-Path { 'MockHandle' }
function Test-Path { $true }
function Get-Process($Name, $Id) {
    if ($Id -eq $PID) { return [pscustomobject]@{ SessionId = 1 } }
    if ($test.Process) { [pscustomobject]@{ SessionId = 1; Id = 5692; ProcessName = $test.Process } }
    [pscustomobject]@{ SessionId = 2; Id = 123; ProcessName = 'KakaoTalkUI' }
}
$handleCalls = [Collections.Generic.List[string]]::new()
function MockHandle {
    $handleCalls.Add($args[0])
    if ($args[2] -eq 123 -or $args[3] -eq 123) { throw 'Scanned another session' }
    switch ($args[0]) {
        '-a' {
            $global:LASTEXITCODE = [int]$test.ScanExit
            $test.Rows
        }
        '-c' {
            [void]$closeCalls.Add("$($args[3]):$($args[1])")
            $global:LASTEXITCODE = [int]$test.CloseExit
            if ($test.CloseExit) { 'Error closing handle:' } else { 'Handle closed.' }
        }
        default { throw "Unexpected Handle arguments: $args" }
    }
}

$tests = @(
    @{ Name = 'original Qt candidate'; Rows = $normal; Close = '5692:E4'; Status = 0 },
    @{ Name = 'unrelated second pipe'; Rows = $normal + $otherPipeLine; Close = '5692:E4'; Status = 0 },
    @{ Name = 'duplicate handles for the same pipe'; Rows = $normal + ($pipeLine -replace 'F0:', 'F4:'); Close = '5692:E4'; Status = 0 },
    @{ Name = 'separator normalized'; Rows = $otherObjects; Close = '5692:3D8'; Status = 0 },
    @{ Name = 'one pair plus unrelated section'; Rows = $normal + $otherObjects[0..1]; Close = '5692:E4'; Status = 0 },
    @{ Name = 'two matching pairs'; Rows = $normal + $otherObjects; Status = 1; Message = 'Ambiguous' },
    @{ Name = 'no visible pipe'; Rows = @($section, $sem); Status = 1; Message = '0 compatible pipe names' },
    @{ Name = 'wrong pipe'; Rows = @($otherPipeLine, $section, $sem); Status = 1; Message = '0 matching Qt lock pairs' },
    @{ Name = 'missing semaphore'; Rows = @($pipeLine, $section); Status = 1 },
    @{ Name = 'wrong object types'; Rows = @($pipeLine, ($section -replace 'Section', 'File'), $sem); Status = 1 },
    @{ Name = 'wrong semaphore type'; Rows = @($pipeLine, $section, ($sem -replace 'Semaphore', 'Mutant')); Status = 1 },
    @{ Name = 'section in another session'; Rows = @($pipeLine, ($section -replace 'Sessions\\1', 'Sessions\2'), $sem); Status = 1 },
    @{ Name = 'semaphore in another session'; Rows = @($pipeLine, $section, ($sem -replace 'Sessions\\1', 'Sessions\2')); Status = 1 },
    @{ Name = 'case-sensitive Qt object key'; Rows = @($pipeLine, ($section -replace 'fapOae', 'FapOae'), $sem); Status = 1 },
    @{ Name = 'two section handles for one pipe'; Rows = $normal + ($section -replace 'E4:', 'EA:'); Status = 1; Message = 'Ambiguous' },
    @{ Name = 'second ambiguous key must not be discarded'; Rows = $normal + $otherObjects + ($otherObjects[1] -replace '3D8:', '3DC:'); Status = 1 },
    @{ Name = 'legacy GUID'; Process = 'KakaoTalk'; Rows = @($legacy); Close = '5692:678'; Status = 0 },
    @{ Name = 'no process in session'; Process = ''; Status = 1; Message = 'KakaoTalk not running' },
    @{ Name = 'scan failure'; Rows = $normal; ScanExit = 5; Status = 1; Message = 'Handle scan failed' },
    @{ Name = 'close failure'; Rows = $normal; Close = '5692:E4'; CloseExit = 6; Status = 1; Message = 'Could not close lock handle' },
    @{ Name = 'scan only'; Rows = $normal + $otherPipeLine; Options = @{ ScanOnly = $true }; Status = 0; Message = 'Identified 1 lock handle\(s\); none closed' },
    @{ Name = 'scan only no match'; Rows = @($section, $sem); Options = @{ ScanOnly = $true }; Status = 1; Message = '0 compatible pipe names' },
    @{ Name = 'scan only counts unsupported pipe shapes'; Rows = @($section, $sem, ' F0: File \Device\NamedPipe\Unknown'); Options = @{ ScanOnly = $true }; Status = 1; Message = '1 named-pipe handles; 1 Qt sections; 1 Qt semaphores' },
    @{ Name = 'scan only legacy'; Process = 'KakaoTalk'; Rows = @($legacy); Options = @{ ScanOnly = $true }; Status = 0; Message = 'Identified 1 lock handle\(s\); none closed' }
)

foreach ($test in $tests) {
    if (-not $test.ContainsKey('Process')) { $test.Process = 'KakaoTalkUI' }
    $options = if ($test.Options) { $test.Options } else { @{} }
    $closeCalls = [Collections.Generic.List[string]]::new()
    $global:LASTEXITCODE = 0
    $log = & $scriptPath @options 6>&1 | Out-String
    if (($closeCalls -join ',') -ne [string]$test.Close -or $LASTEXITCODE -ne $test.Status -or ($test.Message -and $log -notmatch $test.Message) -or $log -match 'qipc_|Device\\NamedPipe') {
        throw "$($test.Name): unexpected close call(s) [$($closeCalls -join ',')] or exit $LASTEXITCODE`n$log"
    }
    "PASS $($test.Name)"
}

$test = $tests[0]
$handleCalls.Clear()
$rejected = $false
try {
    & $scriptPath -ScanOnyl 6>&1 | Out-Null
} catch [System.Management.Automation.ParameterBindingException] {
    $rejected = $true
}
if (-not $rejected -or $handleCalls.Count -ne 0) {
    throw 'Misspelled scan-only flag reached the handle tool'
}
'PASS unknown argument rejected'
