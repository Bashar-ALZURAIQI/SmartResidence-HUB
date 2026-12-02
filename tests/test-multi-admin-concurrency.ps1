# Eşzamanlı yönetici oluşturma yarışını sentetik kopyada sınar.
param([string]$Server='.\SQLEXPRESS',[string]$Database='SmartResidenceDB_Isolated_OpenCodeAdmin')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $root
$connection=@('-S',$Server,'-E','-C','-b','-I','-f','65001','-d',$Database)
function Query([string]$sql){((& sqlcmd @connection -h -1 -W -Q ("SET NOCOUNT ON; "+$sql)) -join '').Trim()}
$nur=Query "SELECT SiteId FROM dbo.Sites WHERE Code=N'NUR-01';"
$actor=Query "SELECT UserId FROM dbo.Users WHERE Username=N'nur-yonetici-01';"
if($nur -notmatch '^\d+$' -or $actor -notmatch '^\d+$'){throw 'Yarış testi verisi eksik.'}
$username='test-race-'+[Guid]::NewGuid().ToString('N').Substring(0,8)
$arguments=@('-S',$Server,'-E','-C','-b','-I','-f','65001','-d',$Database,
    '-v',"Seconds=8","Site=$nur","Actor=$actor","Username=$username",
    '-i','database/tests/test-multi-admin-race.sql')
$jobs=@('Birinci','İkinci') | ForEach-Object {
    Start-Job -ArgumentList @($arguments,(Get-Location).Path,$_) -ScriptBlock {
        param($arguments,$directory,$label)
        Set-Location -LiteralPath $directory
        $output=& sqlcmd @arguments 2>&1
        [pscustomobject]@{Label=$label;Code=$LASTEXITCODE;Output=($output -join ' ')}
    }
}
try {
    $results=$jobs | Wait-Job -Timeout 60 | Receive-Job
    $jobs | Remove-Job -Force
    if(@($results).Count -ne 2){throw 'Yarış oturumları tamamlanmadı.'}
    $succeeded=@($results | Where-Object {$_.Code -eq 0}).Count
    $failed=@($results | Where-Object {$_.Code -ne 0}).Count
    if($succeeded -ne 1 -or $failed -ne 1){
        $results | ForEach-Object { "DEBUG $($_.Label): kod=$($_.Code) çıktı=$($_.Output)" }
        throw "Yarış sonucu beklenmedik: $succeeded başarılı, $failed başarısız."
    }
    $rows=Query "SELECT COUNT(*) FROM dbo.Users WHERE Username=N'$username';"
    $audits=Query "SELECT COUNT(*) FROM dbo.AuditLogs WHERE EntityType=N'Administrator' AND ActionCode=N'Create' AND EntityId IN (SELECT UserId FROM dbo.Users WHERE Username=N'$username');"
    if($rows -ne '1' -or $audits -ne '1'){throw "Yarış verisi tutarsız: $rows hesap, $audits denetim kaydı."}
    "PASS: Eşzamanlı oluşturma tek hesap ve tek denetim kaydı üretti."
}
finally {
    $jobs | Remove-Job -Force -ErrorAction SilentlyContinue
    $null=Query "DELETE dbo.AuditLogs WHERE EntityType=N'Administrator' AND EntityId IN (SELECT UserId FROM dbo.Users WHERE Username=N'$username');"
    $null=Query "DELETE dbo.UserRoles WHERE UserId IN (SELECT UserId FROM dbo.Users WHERE Username=N'$username');"
    $null=Query "DELETE dbo.Users WHERE Username=N'$username';"
}
