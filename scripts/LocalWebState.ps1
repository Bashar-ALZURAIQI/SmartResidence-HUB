function Get-LocalWebSettings {
    $server='.\SQLEXPRESS'
    $database='SmartResidenceDB'
    $port=5094
    if($env:SMARTRESIDENCE_SQL_INSTANCE){
        $server=$env:SMARTRESIDENCE_SQL_INSTANCE
        if($server -notmatch '^(?:\.|localhost|\(local\)|[a-zA-Z0-9][a-zA-Z0-9.-]*)(?:\\[a-zA-Z0-9_]+)?$'){
            throw 'SQL Server örneği sunucu veya sunucu\örnek biçiminde olmalıdır.'
        }
    }
    if($env:SMARTRESIDENCE_LOCAL_PORT){
        if(![int]::TryParse($env:SMARTRESIDENCE_LOCAL_PORT,[ref]$port) -or $port -lt 1024 -or $port -gt 65535){
            throw 'Yerel bağlantı noktası 1024 ile 65535 arasında olmalıdır.'
        }
    }
    if($env:SMARTRESIDENCE_LOCAL_DATABASE){
        $database=$env:SMARTRESIDENCE_LOCAL_DATABASE
        if($database -notmatch '^SmartResidenceDB_Isolated_[a-zA-Z0-9_]{1,48}$'){
            throw 'Ayrı yerel veritabanı adı SmartResidenceDB_Isolated_ ile başlamalıdır.'
        }
    }
    [pscustomobject]@{Server=$server;Database=$database;Port=$port}
}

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
