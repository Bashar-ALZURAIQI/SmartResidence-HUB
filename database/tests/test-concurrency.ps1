# Depo kökünden çalıştırın. Geri yüklenen test kopyasında bir ödeme kalır.
param([string]$Server = '.\SQLEXPRESS')
$ErrorActionPreference = 'Stop'
$connection = @('-S', $Server, '-E', '-C', '-b', '-I', '-f', '65001', '-d', 'SmartResidenceDB_Phase3Test')
$query = "SET NOCOUNT ON; SELECT CONVERT(decimal(19,2), d.OutstandingDebt * 0.60) FROM dbo.Units u JOIN dbo.Sites s ON s.SiteId=u.SiteId CROSS APPLY dbo.fn_GetUnitOutstandingDebt(u.UnitId,dbo.fn_BusinessDate()) d WHERE s.Code=N'DEMO-02' AND u.UnitNumber=N'4';"
$amount = ((& sqlcmd @connection -h -1 -W -Q $query) -join '').Trim()
if ($LASTEXITCODE -ne 0 -or $amount -notmatch '^\d+\.\d{2}$') { throw 'Yarış testi tutarı okunamadı.' }
$first = [guid]::NewGuid().ToString()
$second = [guid]::NewGuid().ToString()
$variables = @('-v', "RaceAmount=$amount", "FirstOperation=$first", "SecondOperation=$second")
$job = Start-Job -ArgumentList @($Server, $amount, $first, $second, (Get-Location).Path) -ScriptBlock {
    param($server, $amount, $first, $second, $directory)
    Set-Location -LiteralPath $directory
    & sqlcmd -S $server -E -C -b -I -f 65001 -d SmartResidenceDB_Phase3Test -v "RaceAmount=$amount" "FirstOperation=$first" "SecondOperation=$second" -i database/tests/test-concurrency-first.sql
    if ($LASTEXITCODE -ne 0) { throw 'Birinci SQL oturumu başarısız.' }
}
try {
    $ready = $false
    $watch = [Diagnostics.Stopwatch]::StartNew()
    while ($watch.Elapsed.TotalSeconds -lt 12 -and $job.State -notin @('Failed','Completed','Stopped')) {
        $lock = ((& sqlcmd @connection -h -1 -W -Q "SET NOCOUNT ON; SELECT APPLOCK_TEST('public','SmartResidence.Finance','Exclusive','Session');") -join '').Trim()
        if ($LASTEXITCODE -ne 0) { throw 'Kilit durumu okunamadı.' }
        if ($lock -eq '0') { $ready = $true; break }
        Start-Sleep -Milliseconds 150
    }
    if (!$ready) { throw 'Birinci oturumun kilidi gözlenemedi.' }
    & sqlcmd @connection @variables -i database/tests/test-concurrency-second.sql
    if ($LASTEXITCODE -ne 0) { throw 'İkinci SQL oturumu başarısız.' }
    $null = Wait-Job -Job $job -Timeout 20
    Receive-Job -Job $job
    if ($job.State -ne 'Completed') { throw 'Birinci SQL oturumu tamamlanmadı.' }
}
finally {
    Remove-Job -Job $job -Force
}
