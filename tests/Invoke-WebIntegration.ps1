# Ayrı sentetik SQL kopyasında web entegrasyon testini çalıştırır.
param([int]$Port=5095)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $root
$db='SmartResidenceDB_Phase3Test'
$env:ASPNETCORE_ENVIRONMENT='Development'
$env:ASPNETCORE_URLS="http://127.0.0.1:$Port"
$env:ConnectionStrings__SmartResidence="Server=.\SQLEXPRESS;Database=$db;Integrated Security=True;Encrypt=True;TrustServerCertificate=True"
$env:Database__ApplicationRolePassword=[Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32))+'a!'
$env:Demo__AdminPassword=[Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))
$env:Demo__ResidentPassword=[Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))
& sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -d $db -i database/apply-phase-4.sql
if($LASTEXITCODE){throw 'Test SQL kurulumu başarısız.'}
& dotnet run --no-build --no-launch-profile --project src/SmartResidence.Web -- --hazirla
if($LASTEXITCODE){throw 'Sentetik test hesabı kurulumu başarısız.'}

$log=Join-Path ([IO.Path]::GetTempPath()) ('smartresidence-web-'+[guid]::NewGuid())
$launch=@{ FilePath=(Get-Command dotnet).Source; ArgumentList=@('run','--no-build','--no-launch-profile','--project','src/SmartResidence.Web')
    WorkingDirectory=$root; WindowStyle='Hidden'; PassThru=$true; RedirectStandardOutput=($log+'.out'); RedirectStandardError=($log+'.err') }
$process=Start-Process @launch
$base=[uri]"http://127.0.0.1:$Port"
function New-Session {
    $handler=[Net.Http.HttpClientHandler]::new()
    $handler.AllowAutoRedirect=$false
    $handler.UseProxy=$false
    $client=[Net.Http.HttpClient]::new($handler)
    $client.BaseAddress=$base
    $client.Timeout=[TimeSpan]::FromSeconds(10)
    $client
}
function Send($client,$path,$fields=$null) {
    if($null -eq $fields){$response=$client.GetAsync($path).GetAwaiter().GetResult()}
    else {
        $body=[Collections.Generic.Dictionary[string,string]]::new()
        foreach($entry in $fields.GetEnumerator()){$body.Add([string]$entry.Key,[string]$entry.Value)}
        $content=[Net.Http.FormUrlEncodedContent]::new($body)
        $response=$client.PostAsync($path,$content).GetAwaiter().GetResult()
    }
    try {
        [pscustomobject]@{Status=[int]$response.StatusCode; Text=$response.Content.ReadAsStringAsync().GetAwaiter().GetResult(); Location=[string]$response.Headers.Location}
    } finally {$response.Dispose()}
}
function Token($page) {
    $match=[regex]::Match($page.Text,'<input\b(?=[^>]*name="__RequestVerificationToken")(?=[^>]*value="([^"]+)")[^>]*>')
    if(!$match.Success){throw 'Form doğrulama anahtarı bulunamadı.'}
    [Net.WebUtility]::HtmlDecode($match.Groups[1].Value)
}
function Verify($condition,$label) {
    if(!$condition){throw "FAIL: $label"}
    "PASS: $label"
}
function Login($client,$username,$pw) {
    $page=Send $client '/Account/Login'
    Send $client '/Account/Login' @{Username=$username;Password=$pw;__RequestVerificationToken=(Token $page)}
}
function SqlValue($query) {
    $out=& sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -d $db -h -1 -W -Q ("SET NOCOUNT ON; "+$query)
    if($LASTEXITCODE){throw 'Doğrulama SQL sorgusu başarısız.'}
    (($out -join '')).Trim()
}

try {
    $anon=New-Session
    $ready=$null
    for($i=0;$i -lt 35 -and !$ready;$i++){
        try{$ready=Send $anon '/Account/Login'}catch{Start-Sleep -Milliseconds 350}
        if($process.HasExited){throw 'Web uygulaması başlayamadı.'}
    }
    Verify ($ready.Status -eq 200) 'Loopback ve giriş sayfası'
    Verify ((Send $anon '/Admin/Workspace/dashboard').Status -eq 302) 'Oturumsuz yönetici yönlendirmesi'
    Verify ((Send $anon '/Account/Login' @{Username='ornek-yonetici-01';Password='invalid'}).Status -eq 400) 'CSRF belirteci olmadan POST reddi'
    $bad=Login $anon 'ornek-yonetici-01' 'gecersiz-yerel-parola'
    Verify ($bad.Status -eq 200 -and [Net.WebUtility]::HtmlDecode($bad.Text).Contains('Kullanıcı adı veya parola geçersiz.')) 'Hatalı parola'
    $special=Login $anon "ornek-yonetici-01' OR '1'='1" 'gecersiz-yerel-parola'
    Verify ($special.Status -eq 200 -and [Net.WebUtility]::HtmlDecode($special.Text).Contains('Kullanıcı adı veya parola geçersiz.')) 'Parametreli girişte SQL özel karakterleri'
    $admin=New-Session
    $resident=New-Session
    $adminLogin=Login $admin 'ornek-yonetici-01' $env:Demo__AdminPassword
    $residentLogin=Login $resident 'ornek-sakin-01-1' $env:Demo__ResidentPassword
    Verify ($adminLogin.Status -eq 302 -and $residentLogin.Status -eq 302) 'SQL hesaplarıyla iki rolün oturumu'
    Verify ((Send $admin '/').Location -like '*Admin*' -and (Send $resident '/').Location -like '*Resident*') 'Role göre yönlendirme'
    $blocked=Send $resident '/Admin/Workspace/dashboard'
    Verify ($blocked.Status -eq 302 -and $blocked.Location -like '*Denied*') 'Sakin yönetici ekranına giremez'

    $site=SqlValue "SELECT SiteId FROM dbo.Sites WHERE Code='DEMO-01';"
    $otherSite=SqlValue "SELECT SiteId FROM dbo.Sites WHERE Code='DEMO-02';"
    $unit=SqlValue "SELECT UnitId FROM dbo.Units WHERE SiteId=$site AND UnitNumber='1';"
    $unit2=SqlValue "SELECT UnitId FROM dbo.Units WHERE SiteId=$site AND UnitNumber='2';"
    $category=SqlValue 'SELECT MIN(CategoryId) FROM dbo.MaintenanceCategories;'
    $otherRequest=SqlValue "SELECT MIN(RequestId) FROM dbo.MaintenanceRequests WHERE UnitId=$unit2;"
    $today=SqlValue 'SELECT CONVERT(char(10),dbo.fn_BusinessDate(),23);'
    $dashboard=Send $admin "/Admin/Workspace/dashboard?siteId=$site"
    if($dashboard.Status -ne 200 -or !$dashboard.Text.Contains('data-chart=')){
        $heading=[regex]::Match($dashboard.Text,'<h1>[^<]*</h1>').Value
        "Dashboard tanısı: HTTP $($dashboard.Status), $($dashboard.Location), $heading"
        if($dashboard.Status -eq 400){"Dashboard filtre yanıtı: $($dashboard.Text)"}
    }
    Verify ($dashboard.Status -eq 200 -and $dashboard.Text.Contains('data-chart=') -and $dashboard.Text.Contains('metric-grid')) 'Dashboard ve SQL grafik verileri'
    $expected=SqlValue "SELECT COUNT(*) FROM dbo.Units WHERE SiteId=$site;"
    Verify ([Net.WebUtility]::HtmlDecode($dashboard.Text) -match "(?s)Bağımsız bölüm</span>\s*<strong>$expected</strong>") 'Dashboard bağımsız bölüm toplamı SQL ile eşleşiyor'
    $badSite=Send $admin "/Admin/Workspace/dashboard?siteId=$otherSite"
    Verify ($badSite.Status -eq 302 -and $badSite.Location -like '*Denied*') 'Başka site sorgusu reddi'
    foreach($section in @('sites','blocks','units','unit-types','tariffs','expense-types','residents','dues','expenses','payments','maintenance')){
        $page=Send $admin "/Admin/Workspace/${section}?siteId=$site"
        Verify ($page.Status -eq 200 -and $page.Text.Contains('table')) "Yönetici ekranı $section"
    }
    foreach($report in @('Debt','Monthly','Expenses','Maintenance')){
        $page=Send $admin "/Admin/Workspace/reports?siteId=$site&report=$report"
        Verify ($page.Status -eq 200 -and $page.Text.Contains('table')) "SQL raporu $report"
    }
    $mine=Send $resident "/Resident/Portal?unitId=$unit"
    Verify ($mine.Status -eq 200 -and $mine.Text.Contains('Güncel borç')) 'Sakin portalı ve güncel borç'
    $badUnit=Send $resident "/Resident/Portal?unitId=$unit2"
    $badRequest=Send $resident "/Resident/Portal?unitId=$unit&requestId=$otherRequest"
    Verify ($badUnit.Status -eq 302 -and $badUnit.Location -like '*Denied*' -and $badRequest.Location -like '*Denied*') 'Sakin URL bölüm ve talep izolasyonu'
    $tampered=Send $resident "/Resident/Portal?unitId=$unit2" @{
        CategoryId=$category;TargetDate=$today;Description='Sentetik yetki testi';__RequestVerificationToken=(Token $mine)
    }
    Verify ($tampered.Status -eq 302 -and $tampered.Location -like '*Denied*') 'Değiştirilmiş sakin form kimliği reddi'
    $marker='<b>Yerel entegrasyon işareti '+[Guid]::NewGuid().ToString('N')+'</b>'
    $made=Send $resident "/Resident/Portal?unitId=$unit" @{
        CategoryId=$category;TargetDate=$today;Description=$marker;__RequestVerificationToken=(Token $mine)
    }
    Verify ($made.Status -eq 302 -and $made.Location -notlike '*Denied*') 'Yetkili sakin talebi oluşturdu'
    $encoded=Send $resident "/Resident/Portal?unitId=$unit"
    Verify ($encoded.Text.Contains('&lt;b&gt;Yerel entegrasyon') -and !$encoded.Text.Contains('<b>Yerel entegrasyon')) 'Kullanıcı açıklaması HTML olarak kodlandı'
    $adminMaintenance=Send $admin "/Admin/Workspace/maintenance?siteId=$site"
    Verify ($adminMaintenance.Text.Contains('&lt;b&gt;Yerel entegrasyon')) 'Yönetici talebi aynı SQL verisinden görüyor'

    $paymentPath="/Admin/Workspace/payments?siteId=$site&unitId=$unit2"
    $paymentPage=Send $admin $paymentPath
    $op=[guid]::NewGuid().ToString()
    $invalid=Send $admin $paymentPath @{
        Operation='payment';OperationId=$op;'Input[unit]'=$unit2;'Input[amount]'='0';'Input[method]'='Cash';__RequestVerificationToken=(Token $paymentPage)
    }
    Verify ($invalid.Status -eq 200 -and [Net.WebUtility]::HtmlDecode($invalid.Text).Contains('Ödeme tutarı, yöntemi, tarihi veya işlem kimliği geçersiz.')) 'SQL K4 hata mesajı'
    $valid=Send $admin $paymentPath @{
        Operation='payment';OperationId=$op;'Input[unit]'=$unit2;'Input[amount]'='1.25';'Input[method]'='Cash';__RequestVerificationToken=(Token $invalid)
    }
    Verify ($valid.Status -eq 302 -and $valid.Location -notlike '*Denied*') 'Yetkili ödeme işlemi'
    $allocation=SqlValue "SELECT CONVERT(varchar(20),SUM(pa.PrincipalAmount+pa.LateFeeAmount)) FROM dbo.Payments p JOIN dbo.PaymentAllocations pa ON pa.PaymentId=p.PaymentId WHERE p.OperationId='$op';"
    Verify ($allocation -eq '1.25') 'SQL ödeme dağıtımı toplamı'
    $statement=Send $admin $paymentPath
    Verify ([Net.WebUtility]::HtmlDecode($statement.Text).Contains('Hesaplanan gecikme') -and [Net.WebUtility]::HtmlDecode($statement.Text).Contains('Ödeme dağıtımı')) 'Gecikme ve dağıtım arayüzü'
    $dues=Send $admin "/Admin/Workspace/dues?siteId=$site"
    $month=[DateTime]::ParseExact($today,'yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture).ToString('yyyy-MM')
    $generated=Send $admin "/Admin/Workspace/dues?siteId=$site" @{
        Operation='dues';'Input[month]'=$month;__RequestVerificationToken=(Token $dues)
    }
    Verify ($generated.Status -eq 302 -and $generated.Location -notlike '*Denied*') 'Tahakkuk oluşturma SQL prosedürü'

    Verify ((Send $anon '/css/site.css').Status -eq 200 -and (Send $anon '/lib/chart/chart.umd.min.js').Status -eq 200 -and (Send $anon '/lib/bootstrap/dist/css/bootstrap.min.css').Status -eq 200) 'CSS ve Chart.js loopback üzerinden sunuluyor'
    Verify ($dashboard.Text -notmatch '(?i)(?:src|href)="https?://' -and $ready.Text -notmatch '(?i)(?:src|href)="https?://') 'Ekran kaynakları harici host kullanmıyor'
    $logout=Send $resident '/Account/Logout' @{__RequestVerificationToken=(Token $encoded)}
    Verify ($logout.Status -eq 302 -and (Send $resident '/Resident/Portal').Location -like '*Login*') 'Çıkış ve oturum iptali'
}
finally {
    if(!$process.HasExited){$process.Kill($true);$process.WaitForExit()}
    foreach($key in @('ConnectionStrings__SmartResidence','Database__ApplicationRolePassword','Demo__AdminPassword','Demo__ResidentPassword')){
        [Environment]::SetEnvironmentVariable($key,$null,'Process')
    }
    if(Test-Path ($log+'.err')){Get-Content ($log+'.err') -Tail 18}
    if(Test-Path ($log+'.out')){Get-Content ($log+'.out') -Tail 18 | Where-Object {$_ -notmatch 'ConnectionString|password'}}
}
