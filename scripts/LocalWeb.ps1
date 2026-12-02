# Windows'un yerleşik PowerShell 5.1 ortamında yerel uygulamayı yönetir.
param([ValidateSet('Start','Stop','Status','Accounts')][string]$Action='Start',[switch]$NoBrowser)
$ErrorActionPreference='Stop'
trap {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
$root=Split-Path $PSScriptRoot -Parent
. (Join-Path $PSScriptRoot 'LocalWebState.ps1')
Set-Location -LiteralPath $root
$project=Join-Path $root 'src/SmartResidence.Web'
$exe=Join-Path $project 'bin/Release/net10.0/SmartResidence.Web.exe'
$settings=Get-LocalWebSettings
$server=$settings.Server
$database=$settings.Database
$port=$settings.Port
$url="http://127.0.0.1:$port"
$local=Join-Path $root 'submission-local'
$packageRevision=Join-Path $local 'web-package-version.txt'
if($env:SMARTRESIDENCE_LOCAL_DATABASE){$local=Join-Path $local $database}
$credentials=Join-Path $local 'phase5-credentials.clixml'
$receipt=Join-Path $local 'web-process.json'
$revision=Join-Path $local 'web-sql-version.txt'


function Confirm-Result([string]$Message) { if($LASTEXITCODE -ne 0){throw $Message} }
function Get-Health {
    try {
        $request=[Net.HttpWebRequest]::Create("$url/health/local")
        $request.Proxy=$null
        $request.Timeout=2000
        $reply=$request.GetResponse()
        try { return [int]$reply.StatusCode -eq 200 } finally { $reply.Dispose() }
    } catch { return $false }
}
function New-Secret([int]$Length) {
    $bytes=New-Object byte[] $Length
    $random=[Security.Cryptography.RandomNumberGenerator]::Create()
    try {$random.GetBytes($bytes)} finally {$random.Dispose()}
    ConvertTo-SecureString ([BitConverter]::ToString($bytes).Replace('-','')+'Aa!') -AsPlainText -Force
}

if($Action -in @('Start','Stop')){
    $mutex=Enter-LocalWebLock $root
}
$owned=Get-OwnedWebProcess $receipt $exe
if($Action -eq 'Accounts'){
    if(!(Test-Path -LiteralPath $credentials)){throw 'Önce START.cmd çalıştırın.'}
    $stored=Import-Clixml -LiteralPath $credentials
    if(!(Test-Path -LiteralPath $revision)){throw 'Hesap kurulumu tamamlanmadı. START.cmd çalıştırın.'}
    foreach($name in @('Admin','Resident','NurAdmin1','NurAdmin2','SelamAdmin1','SelamAdmin2')){
        $hasAccount=if($stored -is [hashtable]){$stored.ContainsKey($name)}else{[bool]$stored.PSObject.Properties[$name]}
        if($hasAccount){
            $account=$stored[$name]
            Write-Output ('{0}: {1}' -f $account.UserName,$account.GetNetworkCredential().Password)
        }
    }
    exit 0
}
if($Action -eq 'Status'){
    if($owned){Write-Output ('SmartResidence HUB: çalışıyor (PID {0})' -f $owned.Process.Id)}
    else{Write-Output 'SmartResidence HUB: durdu'}
    if($owned -and (Get-Health)){Write-Output 'SQL: uygulama rolüyle erişilebilir';exit 0}
    & sqlcmd -S $server -E -C -b -l 4 -d $database -Q 'SET NOCOUNT ON; SELECT 1;' | Out-Null
    if($LASTEXITCODE -eq 0){Write-Output 'SQL: Windows kimliğiyle erişilebilir';exit 0}
    throw 'SQL Server bağlantısı kurulamadı.'
}
if($Action -eq 'Stop'){
    if(!$owned){Write-Output 'SmartResidence HUB zaten durdu.';exit 0}
    if($owned.EventName -notmatch '^Local\\SmartResidence_[0-9a-f]{32}$'){throw 'Kapanış kimliği geçersiz.'}
    $signal=[Threading.EventWaitHandle]::OpenExisting($owned.EventName)
    try { $null=$signal.Set() } finally { $signal.Dispose() }
    if(!$owned.Process.WaitForExit(10000)){throw 'Uygulama kapanış işlemini tamamlamadı.'}
    Remove-Item -LiteralPath $receipt
    Write-Output 'SmartResidence HUB durduruldu.'
    exit 0
}
if($owned){
    if(!(Get-Health)){throw 'Uygulama çalışıyor ancak SQL bağlantısı hazır değil. STATUS.cmd ile denetleyin.'}
    if(!$NoBrowser){Start-Process $url}
    Write-Output $url
    exit 0
}
$listener=New-Object Net.Sockets.TcpClient
try {
    try {$listener.Connect('127.0.0.1',$port)} catch [Net.Sockets.SocketException] {}
    if($listener.Connected){throw "$port bağlantı noktası başka bir süreç tarafından kullanılıyor."}
} finally {$listener.Dispose()}

if(!(Get-Command dotnet -CommandType Application -ErrorAction SilentlyContinue) -or
    !(& dotnet --list-sdks | Where-Object {$_ -match '^10\.'})){
    throw '.NET 10 SDK bulunamadı. SDK kurulumunu ve PATH ayarını denetleyin.'
}
if(!(Get-Command sqlcmd -CommandType Application -ErrorAction SilentlyContinue)){
    throw 'sqlcmd bulunamadı. SQL Server komut satırı araçlarını ve PATH ayarını denetleyin.'
}
$sqlReady=& {
    $ErrorActionPreference='Continue'
    & sqlcmd -S $server -E -C -b -l 5 -d $database -Q 'SET NOCOUNT ON; SELECT 1;' 2>$null | Out-Null
    $LASTEXITCODE -eq 0
}
if(!$sqlReady){
    throw 'SQL Server veya proje veritabanı erişilebilir değil. Örneği, veritabanı adını ve Windows yetkisini denetleyin.'
}

[IO.Directory]::CreateDirectory($local)|Out-Null
if(!(Test-Path -LiteralPath $credentials)){
    @{
        Role=New-Object Management.Automation.PSCredential('SmartResidenceWeb',(New-Secret 36))
        Admin=New-Object Management.Automation.PSCredential('ornek-yonetici-01',(New-Secret 18))
        Resident=New-Object Management.Automation.PSCredential('ornek-sakin-01-1',(New-Secret 18))
    } | Export-Clixml -LiteralPath $credentials
}
$stored=Import-Clixml -LiteralPath $credentials
$multiAccounts=@{NurAdmin1='nur-yonetici-01';NurAdmin2='nur-yonetici-02';SelamAdmin1='selam-yonetici-01';SelamAdmin2='selam-yonetici-02'}
$storedChanged=$false
foreach($name in $multiAccounts.Keys){
    $hasAccount=if($stored -is [hashtable]){$stored.ContainsKey($name)}else{[bool]$stored.PSObject.Properties[$name]}
    if(!$hasAccount){
        $stored[$name]=New-Object Management.Automation.PSCredential($multiAccounts[$name],(New-Secret 18))
        $storedChanged=$true
    }
}
if($storedChanged){$stored|Export-Clixml -LiteralPath $credentials}
$env:ASPNETCORE_URLS=$url
$env:ASPNETCORE_ENVIRONMENT='Production'
$env:ConnectionStrings__SmartResidence="Server=$server;Database=$database;Integrated Security=True;Encrypt=True;TrustServerCertificate=True;Connect Timeout=5"
$env:Database__ApplicationRolePassword=$stored.Role.GetNetworkCredential().Password
if(!$env:Documents__Root){$env:Documents__Root=Join-Path $local 'documents'}
$packageFingerprint=(Get-FileHash -LiteralPath (Join-Path $project 'SmartResidence.Web.csproj')).Hash
if(!(Test-Path -LiteralPath (Join-Path $project 'obj/project.assets.json')) -or
    !(Test-Path -LiteralPath $packageRevision) -or
    (Get-Content -Raw -LiteralPath $packageRevision).Trim() -ne $packageFingerprint){
    & dotnet restore $project --ignore-failed-sources
    Confirm-Result 'Paketler hazırlanamadı. İlk kurulumda NuGet erişimini denetleyin.'
    $packageFingerprint | Set-Content -LiteralPath $packageRevision -Encoding ASCII
}
& dotnet build $project --no-restore -c Release
Confirm-Result 'Web uygulaması derlenemedi.'
$entry='database/apply-phase-4.sql'
$extension='database/apply-phase-6.sql'
$administratorExtension='database/apply-phase-10.sql'
$multiAdminSeed='database/seed/02-multi-admin.sql'
$inputs=@($entry,$extension,$administratorExtension,$multiAdminSeed)
foreach($line in Get-Content -LiteralPath $entry,$extension,$administratorExtension){if($line -match '^:r (.+)$'){$inputs+=$Matches[1]}}
$fingerprint=(@($server,$database)+@(($inputs+@($credentials)) | ForEach-Object {(Get-FileHash -LiteralPath $_).Hash})) -join ':'
if(!(Test-Path -LiteralPath $revision) -or (Get-Content -Raw -LiteralPath $revision).Trim() -ne $fingerprint){
    $backupSql="DECLARE @File nvarchar(4000)=CONCAT(CONVERT(nvarchar(2048),SERVERPROPERTY('InstanceDefaultBackupPath')),N'\${database}_Web_',NEWID(),N'.bak'); BACKUP DATABASE [$database] TO DISK=@File WITH COPY_ONLY,CHECKSUM; RESTORE VERIFYONLY FROM DISK=@File WITH CHECKSUM;"
    & sqlcmd -S $server -E -C -b -l 5 -d $database -Q $backupSql
    Confirm-Result 'Yerel SQL yedeği doğrulanamadı.'
    & sqlcmd -S $server -E -C -b -I -f 65001 -d $database -i $entry
    Confirm-Result 'SQL arayüzleri güncellenemedi.'
    $env:Demo__AdminPassword=$stored.Admin.GetNetworkCredential().Password
    $env:Demo__ResidentPassword=$stored.Resident.GetNetworkCredential().Password
    if($database -like 'SmartResidenceDB_Isolated_*'){
        $env:Demo__NurAdmin1Password=$stored.NurAdmin1.GetNetworkCredential().Password
        $env:Demo__NurAdmin2Password=$stored.NurAdmin2.GetNetworkCredential().Password
        $env:Demo__SelamAdmin1Password=$stored.SelamAdmin1.GetNetworkCredential().Password
        $env:Demo__SelamAdmin2Password=$stored.SelamAdmin2.GetNetworkCredential().Password
    } else {
        Remove-Item Env:Demo__NurAdmin1Password,Env:Demo__NurAdmin2Password,Env:Demo__SelamAdmin1Password,Env:Demo__SelamAdmin2Password -ErrorAction SilentlyContinue
    }
    try {
        & $exe --hazirla
        Confirm-Result 'Yerel hesaplar hazırlanamadı.'
        & sqlcmd -S $server -E -C -b -I -f 65001 -d $database -i $extension
        Confirm-Result 'Phase 6 SQL arayüzleri güncellenemedi.'
        if($database -like 'SmartResidenceDB_Isolated_*'){
            & sqlcmd -S $server -E -C -b -I -f 65001 -d $database -i $multiAdminSeed
            Confirm-Result 'Çoklu yönetici sentetik verisi yüklenemedi.'
            & $exe --hazirla
            Confirm-Result 'Çoklu yönetici hesapları hazırlanamadı.'
        }
    } finally {
        Remove-Item Env:Demo__AdminPassword,Env:Demo__ResidentPassword,Env:Demo__NurAdmin1Password,Env:Demo__NurAdmin2Password,Env:Demo__SelamAdmin1Password,Env:Demo__SelamAdmin2Password -ErrorAction SilentlyContinue
    }
    & sqlcmd -S $server -E -C -b -I -f 65001 -d $database -i $administratorExtension
    Confirm-Result 'Yönetici yönetimi SQL arayüzleri güncellenemedi.'
    $fingerprint|Set-Content -LiteralPath $revision -Encoding ASCII
}
$env:SmartResidence__StopEvent='Local\SmartResidence_'+[guid]::NewGuid().ToString('N')
$logs=Join-Path $local 'web-console.log'
$errors=Join-Path $local 'web-errors.log'
$process=Start-Process -FilePath $exe -WorkingDirectory $project -WindowStyle Hidden -PassThru -RedirectStandardOutput $logs -RedirectStandardError $errors
@{Id=$process.Id;StartTicks=$process.StartTime.ToUniversalTime().Ticks.ToString();EventName=$env:SmartResidence__StopEvent}|ConvertTo-Json|Set-Content -LiteralPath $receipt -Encoding ASCII
for($attempt=0;$attempt -lt 60;$attempt++){
    if($process.HasExited){throw 'Uygulama kapanmış. submission-local/web-errors.log ve web-console.log dosyalarını denetleyin.'}
    if(Get-Health){
        if(!$NoBrowser){Start-Process $url}
        Write-Output $url
        exit 0
    }
    Start-Sleep -Milliseconds 250
}
throw 'Web ve SQL hazır olmadı. STATUS.cmd ve yerel günlükleri denetleyin.'
