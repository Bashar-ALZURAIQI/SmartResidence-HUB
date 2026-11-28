# Başlatma, durdurma ve tutarlı yedek aynı proje kilidini paylaşır.
function Enter-LocalWebLock([string]$Root) {
    $sha=[Security.Cryptography.SHA256]::Create()
    try {$key=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Root.ToUpperInvariant()))).Replace('-','')}
    finally {$sha.Dispose()}
    $mutex=New-Object Threading.Mutex($false,('Local\SmartResidence_Command_'+$key))
    try {$acquired=$mutex.WaitOne(0)} catch [Threading.AbandonedMutexException] {$acquired=$true}
    if(!$acquired){$mutex.Dispose();throw 'Bir SmartResidence başlatma, durdurma veya yedek işlemi zaten sürüyor.'}
    $mutex
}

function Get-OwnedWebProcess([string]$Receipt,[string]$Executable) {
    if(!(Test-Path -LiteralPath $Receipt)){return $null}
    $record=Get-Content -Raw -LiteralPath $Receipt | ConvertFrom-Json
    $process=Get-Process -Id $record.Id -ErrorAction SilentlyContinue
    if(!$process -or $process.Path -ne $Executable -or $process.StartTime.ToUniversalTime().Ticks.ToString() -ne $record.StartTicks){return $null}
    [pscustomobject]@{Process=$process;EventName=$record.EventName}
}
