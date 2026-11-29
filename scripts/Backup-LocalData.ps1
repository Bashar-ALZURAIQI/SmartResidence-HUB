# SQL ve belge yedeği yalnızca Windows kimliğiyle, yetkili yerel konsolda çalışır.
param(
    [Parameter(Mandatory=$true)][ValidateSet('Backup','List','Verify','RestoreTest','Audit')][string]$Action,
    [Guid]$Id=[Guid]::Empty,
    [ValidatePattern('\A(?:SmartResidenceDB|SmartResidenceDB_Phase6Regression|SmartResidenceDB_Isolated_[a-zA-Z0-9_]{1,48})\z')][string]$Database='SmartResidenceDB',
    [string]$DocumentsRoot
)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$local=Join-Path $root 'submission-local'
. (Join-Path $PSScriptRoot 'LocalWebState.ps1')
$settings=Get-LocalWebSettings
if($settings.Database -ne 'SmartResidenceDB'){
    if($PSBoundParameters.ContainsKey('Database') -and $Database -ne $settings.Database){throw 'Yedek hedefi yerel çalışma veritabanıyla eşleşmiyor.'}
    $Database=$settings.Database
}
if($Database -like 'SmartResidenceDB_Isolated_*'){$local=Join-Path $local $Database}
$sets=Join-Path $local 'backups'
Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem

function Invoke-LocalSql([string]$Db,[string]$Query) {
    $result=@(& sqlcmd -S $settings.Server -E -C -b -l 5 -h -1 -W -s '|' -d $Db -Q $Query)
    if($LASTEXITCODE){throw 'SQL işlemi başarısız.'}
    $result
}

function Get-Manifest([string]$Db) {
    $query=@"
SET NOCOUNT ON;
IF OBJECT_ID(N'dbo.Documents',N'U') IS NOT NULL
    EXEC(N'SELECT LOWER(REPLACE(CONVERT(varchar(36),StorageKey),''-'',''''))+''.pdf|''+CONVERT(varchar(15),ByteLength)+''|''+Sha256 FROM dbo.Documents;');
IF OBJECT_ID(N'dbo.MaintenanceAttachments',N'U') IS NOT NULL
    EXEC(N'SELECT LOWER(REPLACE(CONVERT(varchar(36),StorageKey),''-'',''''))+''.png|''+CONVERT(varchar(15),ByteLength)+''|''+Sha256 FROM dbo.MaintenanceAttachments;');
"@
    Invoke-LocalSql $Db $query | Where-Object {$_} | Sort-Object
}

function Get-Entries([string[]]$Manifest) {
    $entries=@{}
    foreach($line in $Manifest){
        if($line -notmatch '^(?<name>[a-f0-9]{32}\.(pdf|png))\|(?<length>[0-9]{1,8})\|(?<hash>[A-F0-9]{64})$'){
            throw 'Belge listesi biçimi geçersiz.'
        }
        $entries.Add($Matches.name,[pscustomobject]@{Length=[long]$Matches.length;Hash=$Matches.hash})
    }
    $entries
}

function Confirm-FileHashes([string]$ZipPath,[hashtable]$Entries) {
    $archive=[IO.Compression.ZipFile]::OpenRead($ZipPath)
    try{
        if($archive.Entries.Count -ne $Entries.Count){throw 'Belge arşivi ve SQL listesi farklı.'}
        $seen=@{}
        foreach($file in $archive.Entries){
            if($seen.ContainsKey($file.FullName) -or !$Entries.ContainsKey($file.FullName) -or
                $file.Length -ne $Entries[$file.FullName].Length){throw 'Arşiv dosya listesi geçersiz.'}
            $seen.Add($file.FullName,$true)
            $stream=$file.Open()
            try{$hash=(Get-FileHash -InputStream $stream -Algorithm SHA256).Hash}finally{$stream.Dispose()}
            if($hash -cne $Entries[$file.FullName].Hash){throw 'Fiziksel belge karması eşleşmedi.'}
        }
    }finally{$archive.Dispose()}
}

function Confirm-LocalDirectory([string]$Path) {
    if($Path -notmatch '^[A-Za-z]:[\\/]' -or $Path.StartsWith('\\')){throw 'Yerel mutlak dizin gerekir.'}
    for($dir=[IO.DirectoryInfo]::new([IO.Path]::GetFullPath($Path)); $dir; $dir=$dir.Parent){
        if($dir.Exists -and ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Dizin bir dosya sistemi bağlantısı içeriyor.'}
    }
}

Confirm-LocalDirectory $sets
if($Action -eq 'List'){
    if(!(Test-Path -LiteralPath $sets)){return}
    Get-ChildItem -LiteralPath $sets -Directory | Where-Object {
        $_.Name -match '^[a-f0-9]{32}$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'complete.json'))
    } | Select-Object @{Name='Yedek';Expression={$_.Name}},@{Name='Tarih';Expression={$_.LastWriteTime}}
    return
}

if($Action -eq 'Backup'){$Id=[Guid]::NewGuid()}
elseif($Action -ne 'Audit' -and $Id -eq [Guid]::Empty){throw 'Doğrulanacak yedek kimliği gerekir.'}
$key=$Id.ToString('N')
$destination=Join-Path $sets $key
$zip=Join-Path $destination 'belgeler.zip'
$metadata=Join-Path $destination 'complete.json'
$inventory=Join-Path $destination 'belgeler.txt'
$fileSql="DECLARE @File nvarchar(2048)=CONCAT(CONVERT(nvarchar(2048),SERVERPROPERTY('InstanceDefaultBackupPath')),N'\SmartResidence_Manual_$key.bak');"
Confirm-LocalDirectory $destination

if($Action -in @('Backup','Audit')){
    $mutex=Enter-LocalWebLock $root
    try{
        $owned=Get-OwnedWebProcess (Join-Path $local 'web-process.json') (Join-Path $root 'src/SmartResidence.Web/bin/Release/net10.0/SmartResidence.Web.exe')
        $listener=[Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners() |
            Where-Object {$_.Port -eq $settings.Port} | Select-Object -First 1
        if($owned -or $listener){
            throw 'Tutarlı belge ve SQL kontrolü için önce STOP.cmd çalıştırın.'
        }
        if(!$DocumentsRoot){$DocumentsRoot=$env:Documents__Root}
        if(!$DocumentsRoot){$DocumentsRoot=Join-Path $local 'documents'}
        Confirm-LocalDirectory $DocumentsRoot
        $manifest=@(Get-Manifest $Database)
        $entries=Get-Entries $manifest
        if($Action -eq 'Audit'){
            $missing=0
            $invalid=0
            foreach($name in $entries.Keys){
                $file=Get-Item -LiteralPath (Join-Path $DocumentsRoot $name) -ErrorAction SilentlyContinue
                if(!$file){$missing++;continue}
                if($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
                    $file.Length -ne $entries[$name].Length -or
                    (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -cne $entries[$name].Hash){
                    $invalid++
                }
            }
            $unlisted=0
            if(Test-Path -LiteralPath $DocumentsRoot -PathType Container){
                $unlisted=@(Get-ChildItem -LiteralPath $DocumentsRoot -File -Force | Where-Object {
                    $_.Name -match '^[a-f0-9]{32}\.(pdf|png)$' -and !$entries.ContainsKey($_.Name)
                }).Count
            }
            $after=@(Get-Manifest $Database)
            if(($manifest -join "`n") -cne ($after -join "`n")){throw 'Denetim sırasında SQL belge listesi değişti.'}
            Write-Output "Beklenen=$($entries.Count) Eksik=$missing Gecersiz=$invalid Kayitsiz=$unlisted"
            if($missing -or $invalid -or $unlisted){throw 'Belge mutabakatı fark buldu. Hiçbir dosya değiştirilmedi.'}
            return
        }
        if(Test-Path -LiteralPath $destination){throw 'Yeni yedek dizini zaten var.'}
        [IO.Directory]::CreateDirectory($destination)|Out-Null
        $archive=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
        try{
            foreach($name in $entries.Keys){
                $path=Join-Path $DocumentsRoot $name
                if(!(Test-Path -LiteralPath $path -PathType Leaf) -or ((Get-Item -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint)){
                    throw 'SQL metadata kaydının fiziksel dosyası bulunamadı.'
                }
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$path,$name)|Out-Null
            }
        }finally{$archive.Dispose()}
        Confirm-FileHashes $zip $entries
        Invoke-LocalSql 'master' "$fileSql BACKUP DATABASE [$Database] TO DISK=@File WITH COPY_ONLY,CHECKSUM; RESTORE VERIFYONLY FROM DISK=@File WITH CHECKSUM;"|Out-Host
        $after=@(Get-Manifest $Database)
        if(($manifest -join "`n") -cne ($after -join "`n")){throw 'Yedek sırasında SQL belge listesi değişti.'}
        [IO.File]::WriteAllLines($inventory,[string[]]$manifest)
        @{Database=$Database;Id=$key;CreatedUtc=[DateTime]::UtcNow.ToString('o')} |
            ConvertTo-Json | Set-Content -LiteralPath $metadata -Encoding UTF8
        Write-Output "Yedek kimliği: $key"
    }finally{$mutex.ReleaseMutex();$mutex.Dispose()}
    return
}

if(!(Test-Path -LiteralPath $metadata -PathType Leaf)){throw 'Tamamlanmış yedek bulunamadı.'}
$manifest=[IO.File]::ReadAllLines($inventory)
$entries=Get-Entries $manifest
Confirm-FileHashes $zip $entries
Invoke-LocalSql 'master' "$fileSql RESTORE VERIFYONLY FROM DISK=@File WITH CHECKSUM;" | Out-Host
if($Action -eq 'Verify'){Write-Output "SQL yedeği ve $($entries.Count) fiziksel dosya doğrulandı.";return}

$clone='SmartResidenceDB_Restore_'+[Guid]::NewGuid().ToString('N')
$layout=@(Invoke-LocalSql 'master' "SET NOCOUNT ON; $fileSql RESTORE FILELISTONLY FROM DISK=@File;" | Where-Object {$_ -match '\S'} | ForEach-Object { ,($_ -split '\|',4) })
if($layout.Count -ne 2 -or @($layout | Where-Object {$_.Count -eq 4 -and $_[2] -eq 'D'}).Count -ne 1 -or
    @($layout | Where-Object {$_.Count -eq 4 -and $_[2] -eq 'L'}).Count -ne 1){
    throw 'Test geri yüklemesi tek veri ve tek günlük dosyası gerektirir.'
}
$dataName=($layout | Where-Object {$_[2] -eq 'D'})[0].Trim().Replace("'","''")
$logName=($layout | Where-Object {$_[2] -eq 'L'})[0].Trim().Replace("'","''")
$restore=@"
$fileSql
IF DB_ID(N'$clone') IS NOT NULL THROW 54000,N'Geri yükleme adı zaten var.',1;
DECLARE @Data nvarchar(2048)=CONCAT(CONVERT(nvarchar(2048),SERVERPROPERTY('InstanceDefaultDataPath')),N'\$clone.mdf');
DECLARE @Log nvarchar(2048)=CONCAT(CONVERT(nvarchar(2048),SERVERPROPERTY('InstanceDefaultLogPath')),N'\$clone.ldf');
RESTORE DATABASE [$clone] FROM DISK=@File WITH MOVE N'$dataName' TO @Data, MOVE N'$logName' TO @Log,CHECKSUM;
"@
Invoke-LocalSql 'master' $restore | Out-Host
$actual=@(Get-Manifest $clone)
if(($manifest -join "`n") -cne ($actual -join "`n")){throw 'Geri yüklenen SQL belge listesi eşleşmedi.'}
$target=Join-Path $destination $clone
Confirm-LocalDirectory $target
if(Test-Path -LiteralPath $target){throw 'Geri yükleme dosya dizini zaten var.'}
[IO.Directory]::CreateDirectory($target)|Out-Null
$archive=[IO.Compression.ZipFile]::OpenRead($zip)
try{
    foreach($file in $archive.Entries){
        if(!$entries.ContainsKey($file.FullName)){throw 'Beklenmeyen arşiv girdisi.'}
        [IO.Compression.ZipFileExtensions]::ExtractToFile($file,(Join-Path $target $file.FullName),$false)
    }
}finally{$archive.Dispose()}
foreach($name in $entries.Keys){
    $file=Join-Path $target $name
    if((Get-Item -LiteralPath $file).Length -ne $entries[$name].Length -or
        (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -cne $entries[$name].Hash){
        throw 'Geri yüklenen fiziksel dosya doğrulanamadı.'
    }
}
Write-Output "Ayrı test veritabanı: $clone. Belge listesi ve dosya karmaları eşleşti."
