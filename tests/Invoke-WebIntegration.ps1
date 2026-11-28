# Ayrı sentetik SQL kopyasında web entegrasyon testini çalıştırır.
param([int]$Port=5095,[string]$CaptureDirectory,[switch]$Phase5,[switch]$BrowserOnly,[switch]$ReportExports,
    [switch]$PaymentReceipts,[switch]$Documents,[switch]$Contracts,[switch]$Photos,[switch]$Staff,[switch]$Notifications,
    [switch]$ManageUsers,[switch]$Settings,[switch]$Audit,[switch]$Localization,[switch]$Accessibility)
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
& sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -d $db -i database/apply-phase-6.sql
if($LASTEXITCODE){throw 'Phase 6 test SQL kurulumu başarısız.'}
if($Documents -or $Photos){
    $env:Documents__Root=Join-Path $root ('submission-local/phase6-document-test/'+[guid]::NewGuid().ToString('N'))
}
$prepareAlert=@"
SET NOCOUNT ON;
DECLARE @Unit int=(SELECT u.UnitId FROM dbo.Units u JOIN dbo.Sites s ON s.SiteId=u.SiteId WHERE s.Code='DEMO-01' AND u.UnitNumber='3');
UPDATE dbo.Alerts SET ClosedAt=SYSUTCDATETIME()
WHERE UnitId=@Unit AND AlertType='OverdueDues' AND ClosedAt IS NULL;
DECLARE @After int=(SELECT COALESCE(MAX(AlertId),0) FROM dbo.Alerts WHERE UnitId=@Unit);
SELECT @After;
"@
$previousAlert=((& sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -d $db -h -1 -W -Q $prepareAlert) -join '').Trim()
if($LASTEXITCODE -or $previousAlert -notmatch '^[0-9]+$'){throw 'Uyarı başlangıç durumu hazırlanamadı.'}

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
    if (!$BrowserOnly) {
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
    $newAlertQuery="SELECT COUNT(*) FROM dbo.Alerts a JOIN dbo.Units u ON u.UnitId=a.UnitId WHERE u.SiteId=$site AND u.UnitNumber='3' AND a.AlertType='OverdueDues' AND a.ClosedAt IS NULL AND a.AlertId>$previousAlert;"
    Verify ((SqlValue $newAlertQuery) -eq '1') 'K7 arka plan servisi açılışta uyarıyı yeniler'
    $refresh=Send $admin "/Admin/Workspace/dashboard?siteId=$site" @{Operation='refresh';__RequestVerificationToken=(Token $dashboard)}
    Verify ($refresh.Status -eq 302 -and (SqlValue $newAlertQuery) -eq '1') 'K7 panel yenilemesi açık uyarıyı çoğaltmaz'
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
    if ($ReportExports) {
        $export = "/Admin/Workspace/reports?report=Expenses&download=xlsx"
        Verify ((Send $admin "$export&siteId=$otherSite").Location -like '*Denied*') 'Excel başka siteye kapalı'
        Verify ((Send $resident "$export&siteId=$site").Location -like '*Denied*') 'Excel sakin rolüne kapalı'
        $pdfUrl = $export.Replace('download=xlsx','download=pdf')
        Verify ((Send $admin "$pdfUrl&siteId=$otherSite").Location -like '*Denied*') 'PDF başka siteye kapalı'
        Verify ((Send $resident "$pdfUrl&siteId=$site").Location -like '*Denied*') 'PDF sakin rolüne kapalı'
        Verify ((Send $admin "/Admin/Workspace/reports?siteId=$site&report=Unknown&download=xlsx").Status -eq 400) 'Excel geçersiz raporu reddeder'
        foreach ($report in @('Debt','Monthly','Expenses','Maintenance')) {
            $response = $admin.GetAsync("/Admin/Workspace/reports?siteId=$site&report=$report&download=xlsx").GetAwaiter().GetResult()
            try {
                Verify ($response.IsSuccessStatusCode -and $response.Content.Headers.ContentType.MediaType -eq 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet') "Excel indirme $report"
                $bytes = $response.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
                $stream = [IO.MemoryStream]::new($bytes)
                $archive = [IO.Compression.ZipArchive]::new($stream)
                try {
                    $reader = [IO.StreamReader]::new($archive.GetEntry('xl/worksheets/sheet1.xml').Open())
                    try { [xml]$sheet = $reader.ReadToEnd() } finally { $reader.Dispose() }
                    Verify ($sheet.worksheet.autoFilter.ref -like 'A5:*' -and $sheet.SelectNodes('//*[local-name()="f"]').Count -eq 0) "Excel filtre ve formülsüz hücreler $report"
                    if ($report -eq 'Expenses') {
                        $expectedTotal = [decimal](SqlValue "SELECT COALESCE(SUM(TotalAmount),0) FROM dbo.vw_ExpenseCategorySummary WHERE SiteId=$site;")
                        $lastRow = @($sheet.worksheet.sheetData.row)[-1]
                        Verify ($lastRow.c[2].t -eq 'n' -and [decimal]$lastRow.c[2].v -eq $expectedTotal) 'Excel gider toplamı SQL ile eşleşir'
                    }
                } finally { $archive.Dispose(); $stream.Dispose() }
                if ($CaptureDirectory) {
                    [IO.Directory]::CreateDirectory($CaptureDirectory) | Out-Null
                    [IO.File]::WriteAllBytes((Join-Path (Resolve-Path $CaptureDirectory) "$report.xlsx"), $bytes)
                }
            } finally { $response.Dispose() }
            $pdf = $admin.GetAsync("/Admin/Workspace/reports?siteId=$site&report=$report&download=pdf").GetAwaiter().GetResult()
            try {
                Verify ($pdf.IsSuccessStatusCode -and $pdf.Content.Headers.ContentType.MediaType -eq 'application/pdf') "PDF indirme $report"
                $bytes = $pdf.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
                Verify ($bytes.Length -gt 5 -and [Text.Encoding]::ASCII.GetString($bytes, 0, 5) -eq '%PDF-') "PDF başlığı $report"
                if ($CaptureDirectory) {
                    [IO.File]::WriteAllBytes((Join-Path (Resolve-Path $CaptureDirectory) "$report.pdf"), $bytes)
                }
            } finally { $pdf.Dispose() }
        }
    }
    $mine=Send $resident "/Resident/Portal?unitId=$unit"
    Verify ($mine.Status -eq 200 -and [Net.WebUtility]::HtmlDecode($mine.Text).Contains('Güncel borç')) 'Sakin portalı ve güncel borç'
    if($PaymentReceipts){
        $receiptId=SqlValue "SELECT TOP(1) PaymentId FROM dbo.Payments WHERE UnitId=$unit ORDER BY PaymentId DESC;"
        $otherReceipt=SqlValue "SELECT TOP(1) p.PaymentId FROM dbo.Payments p JOIN dbo.Units u ON u.UnitId=p.UnitId WHERE u.SiteId=$otherSite ORDER BY p.PaymentId DESC;"
        $sameSiteOtherUnit=SqlValue "SELECT TOP(1) PaymentId FROM dbo.Payments WHERE UnitId=$unit2 ORDER BY PaymentId DESC;"
        Verify ($receiptId -match '^\d+$' -and $otherReceipt -match '^\d+$' -and $sameSiteOtherUnit -match '^\d+$') 'Makbuz için sentetik ödemeler'
        $before=SqlValue 'SELECT COUNT(*) FROM dbo.Payments;'
        $adminReceipt=Send $admin "/Receipt/$receiptId"
        $residentReceipt=Send $resident "/Receipt/$receiptId"
        $again=Send $admin "/Receipt/$receiptId"
        $details=[regex]::Match($adminReceipt.Text,'(?s)<dl>.*?</dl>').Value
        Verify ($adminReceipt.Status -eq 200 -and $again.Status -eq 200 -and $adminReceipt.Text.Contains("SRH-$receiptId") -and $again.Text.Contains("SRH-$receiptId") -and $details -and $again.Text.Contains($details)) 'Yönetici makbuzu aynı numarayı ve içeriği döndürür'
        Verify ($residentReceipt.Status -eq 200 -and $residentReceipt.Text.Contains("SRH-$receiptId")) 'Sakin kendi yetkili makbuzunu görür'
        Verify ((Send $resident "/Receipt/${sameSiteOtherUnit}?download=pdf").Status -eq 404) 'Sakin farklı bölümün makbuzunu indiremez'
        Verify ((Send $admin "/Receipt/${otherReceipt}?download=pdf").Status -eq 404) 'Yönetici farklı sitenin makbuzunu indiremez'
        $receiptPdf=$admin.GetAsync("/Receipt/${receiptId}?download=pdf").GetAwaiter().GetResult()
        try{
            Verify ($receiptPdf.IsSuccessStatusCode -and $receiptPdf.Content.Headers.ContentType.MediaType -eq 'application/pdf' -and $receiptPdf.Headers.CacheControl.NoStore) 'Makbuz PDF biçimi ve önbellek koruması'
            if($CaptureDirectory){
                [IO.Directory]::CreateDirectory($CaptureDirectory) | Out-Null
                [IO.File]::WriteAllBytes((Join-Path (Resolve-Path $CaptureDirectory) 'makbuz.pdf'),$receiptPdf.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult())
            }
        } finally { $receiptPdf.Dispose() }
        Verify ((SqlValue 'SELECT COUNT(*) FROM dbo.Payments;') -eq $before) 'Makbuz okuması yeni ödeme oluşturmaz'
    }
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

    $blockPath="/Admin/Workspace/blocks?siteId=$site"
    $blockPage=Send $admin $blockPath
    $blockName='WebTest-'+[guid]::NewGuid().ToString('N')
    $added=Send $admin $blockPath @{
        Operation='definition';ItemId='0';'Input[name]'=$blockName;'Input[active]'='1';__RequestVerificationToken=(Token $blockPage)
    }
    $blockId=SqlValue "SELECT BlockId FROM dbo.Blocks WHERE SiteId=$site AND Name=N'$blockName';"
    Verify ($added.Status -eq 302 -and $blockId -match '^[0-9]+$') 'Blok ekleme SQL tarafından kaydedildi'
    $blockEditPath="$blockPath&recordId=$blockId"
    $editable=Send $admin $blockEditPath
    $edited=Send $admin $blockEditPath @{
        Operation='definition';ItemId=$blockId;'Input[name]'=$blockName;'Input[active]'='0';__RequestVerificationToken=(Token $editable)
    }
    Verify ($edited.Status -eq 302 -and (SqlValue "SELECT CONVERT(int,IsActive) FROM dbo.Blocks WHERE BlockId=$blockId;") -eq '0') 'Blok pasife alınabildi'
    $deleted=Send $admin $blockPath @{Operation='delete';ItemId=$blockId;__RequestVerificationToken=(Token $editable)}
    Verify ($deleted.Status -eq 302 -and (SqlValue "SELECT COUNT(*) FROM dbo.Blocks WHERE BlockId=$blockId;") -eq '0') 'İlişkisiz blok güvenle silindi'

    $residentPath="/Admin/Workspace/residents?siteId=$site"
    $residentForm=Send $admin $residentPath
    $residentName='WebSakin-'+[guid]::NewGuid().ToString('N')
    $createdResident=Send $admin $residentPath @{
        Operation='resident';ItemId='0';'Input[name]'=$residentName;'Input[unit]'=$unit2;
        'Input[relation]'='Tenant';'Input[start]'=$today;'Input[end]'=$today;__RequestVerificationToken=(Token $residentForm)
    }
    Verify ($createdResident.Status -eq 302 -and (SqlValue "SELECT COUNT(*) FROM dbo.Residents r JOIN dbo.UnitResidents ur ON ur.ResidentId=r.ResidentId WHERE r.FullName=N'$residentName' AND ur.UnitId=$unit2;") -eq '1') 'Sakin ve ikamet tek işlemde kaydedildi'

    $expensePath="/Admin/Workspace/expenses?siteId=$site"
    $expensePage=Send $admin $expensePath
    $expenseType=SqlValue 'SELECT MIN(ExpenseTypeId) FROM dbo.ExpenseTypes;'
    $account=SqlValue "SELECT MIN(AccountId) FROM dbo.Accounts WHERE SiteId=$site;"
    $document='WEBTEST-'+[guid]::NewGuid().ToString('N')
    $expense=Send $admin $expensePath @{
        Operation='expense';'Input[date]'=$today;'Input[expenseType]'=$expenseType;'Input[description]'='Web gider testi';
        'Input[amount]'='17.35';'Input[document]'=$document;'Input[account]'=$account;__RequestVerificationToken=(Token $expensePage)
    }
    Verify ($expense.Status -eq 302 -and (SqlValue "SELECT CONVERT(varchar(20),Amount) FROM dbo.Expenses WHERE DocumentNumber=N'$document';") -eq '17.35') 'Gider SQL prosedürüyle kaydedildi'
    Verify ((SqlValue "SELECT COUNT(*) FROM dbo.AuditLogs l JOIN dbo.Expenses e ON e.ExpenseId=l.EntityId WHERE l.SiteId=$site AND l.EntityType='Expense' AND l.ActionCode='Insert' AND l.Description IS NULL AND e.DocumentNumber=N'$document';") -eq '1') 'Gider işlemi güvenli denetim kaydı üretir'
    $past=(Get-Date $today).AddYears(-2).ToString('yyyy-MM-dd')
    $oldReport=Send $admin "/Admin/Workspace/reports?siteId=$site&report=Expenses&fromDate=$past&toDate=$past"
    Verify ($oldReport.Status -eq 200 -and [Net.WebUtility]::HtmlDecode($oldReport.Text).Contains('Bu seçim için kayıt bulunamadı.')) 'Rapor tarih filtresi eski aralığı dışlar'

    $requestId=SqlValue "SELECT MAX(RequestId) FROM dbo.MaintenanceRequests WHERE UnitId=$unit;"
    $maintenancePath="/Admin/Workspace/maintenance?siteId=$site&recordId=$requestId"
    $editRequest=Send $admin $maintenancePath
    $updated=Send $admin $maintenancePath @{
        Operation='maintenance';ItemId=$requestId;'Input[status]'='Closed';'Input[priority]'='Normal';
        'Input[resolution]'='Web test çözümü';__RequestVerificationToken=(Token $editRequest)
    }
    Verify ($updated.Status -eq 302 -and (SqlValue "SELECT COUNT(*) FROM dbo.MaintenanceStatusHistory WHERE RequestId=$requestId AND NewStatus='Closed';") -eq '1') 'Yönetici talep durumu ve trigger geçmişi'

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
    if($Phase5){
        $env:SR_TEST_SITE=SqlValue "SELECT SiteId FROM dbo.Sites WHERE Code='DEMO-01';"
        $env:SR_TEST_UNIT=SqlValue "SELECT UnitId FROM dbo.Units WHERE SiteId=$env:SR_TEST_SITE AND UnitNumber='2';"
        $env:SR_TEST_TOTAL=SqlValue "SELECT FORMAT(COALESCE(SUM(AccruedAmount),0),'N2','tr-TR') FROM dbo.DuesAccruals WHERE SiteId=$env:SR_TEST_SITE;"
        $fixture=@"
DECLARE @Actor int=(SELECT UserId FROM dbo.Users WHERE Username='ornek-yonetici-01');
DECLARE @Site int=(SELECT SiteId FROM dbo.Sites WHERE Code='DEMO-03');
DECLARE @Role int=(SELECT RoleId FROM dbo.Roles WHERE Code='SiteAdministrator');
IF NOT EXISTS(SELECT 1 FROM dbo.UserRoles WHERE UserId=@Actor AND SiteId=@Site AND RoleId=@Role)
BEGIN
    INSERT dbo.UserRoles VALUES (@Actor,@Site,@Role);
    SELECT 1;
END
ELSE SELECT 0;
"@
        $createdFixture=SqlValue $fixture
        $env:SR_TEST_ALTERNATE=SqlValue "SELECT SiteId FROM dbo.Sites WHERE Code='DEMO-03';"
        $blockPrefix='Phase5-'+[guid]::NewGuid().ToString('N')+'-'
        $null=SqlValue "WITH n AS(SELECT TOP(21) ROW_NUMBER() OVER(ORDER BY UnitId) AS RowNo FROM dbo.Units) INSERT dbo.Blocks(SiteId,Name) SELECT $env:SR_TEST_SITE,N'$blockPrefix'+CONVERT(nvarchar(5),RowNo) FROM n;"
        try {
            $env:SR_TEST_REPORT_EXPORTS=if($ReportExports){'1'}else{'0'}
            $env:SR_TEST_DOCUMENTS=if($Documents){'1'}else{'0'}
            $env:SR_TEST_CONTRACTS=if($Contracts){'1'}else{'0'}
            $env:SR_TEST_SETTINGS=if($Settings){'1'}else{'0'}
            $env:SR_TEST_LOCALIZATION=if($Localization){'1'}else{'0'}
            if($Audit){
                $env:SR_TEST_AUDIT_MARKER='Phase6Audit-'+[guid]::NewGuid().ToString('N')
                $null=SqlValue "WITH n AS(SELECT TOP(25) ROW_NUMBER() OVER(ORDER BY UnitId) AS RowNo FROM dbo.Units) INSERT dbo.AuditLogs(SiteId,EntityType,EntityId,ActionCode,Description) SELECT $env:SR_TEST_SITE,'Expense',950000+RowNo,'Insert',N'$env:SR_TEST_AUDIT_MARKER' FROM n;"
            }
            if($Notifications){
                $env:SR_TEST_NEWS=SqlValue "INSERT dbo.Announcements(SiteId,Title,Body) OUTPUT inserted.AnnouncementId VALUES($env:SR_TEST_SITE,N'Sentetik bildirim doğrulaması',N'Bildirim içeriği');"
            }
            if($ManageUsers){
                $env:SR_TEST_MANAGED_RESIDENT=SqlValue "SELECT ResidentId FROM dbo.Users WHERE Username='ornek-sakin-01-1';"
                $env:SR_TEST_MANAGING_ADMIN=SqlValue "SELECT UserId FROM dbo.Users WHERE Username='ornek-yonetici-01';"
            }
            if($Photos -or $Staff){
                $request=SqlValue @"
DECLARE @Actor int=(SELECT UserId FROM dbo.Users WHERE Username='ornek-sakin-01-1');
DECLARE @Unit int=(SELECT UnitId FROM dbo.Units WHERE SiteId=$env:SR_TEST_SITE AND UnitNumber='1');
DECLARE @Category int=(SELECT MIN(CategoryId) FROM dbo.MaintenanceCategories);
DECLARE @Today date=dbo.fn_BusinessDate();
EXEC dbo.usp_CreateMaintenanceRequest @Actor,@Unit,@Category,N'Sentetik bakım doğrulaması',@Today;
"@
                if($Photos){
                    $env:SR_TEST_PHOTO_REQUEST=$request
                    $env:SR_TEST_OTHER_PHOTO_REQUEST=SqlValue "SELECT MIN(m.RequestId) FROM dbo.MaintenanceRequests m JOIN dbo.Units u ON u.UnitId=m.UnitId WHERE u.SiteId=$env:SR_TEST_SITE AND u.UnitNumber='2';"
                }
                if($Staff){$env:SR_TEST_STAFF_REQUEST=$request}
            }
            if($PaymentReceipts){
                $env:SR_TEST_RECEIPT=SqlValue "SELECT TOP(1) p.PaymentId FROM dbo.Payments p JOIN dbo.Units u ON u.UnitId=p.UnitId WHERE u.SiteId=$env:SR_TEST_SITE AND u.UnitNumber='1' ORDER BY p.PaymentId DESC;"
            }
            & node tests/Capture-Phase5.cjs $CaptureDirectory
            if($LASTEXITCODE){throw 'Phase 5 tarayıcı doğrulaması başarısız.'}
        } finally {
            if($Audit -and $env:SR_TEST_AUDIT_MARKER){$null=SqlValue "DELETE FROM dbo.AuditLogs WHERE SiteId=$env:SR_TEST_SITE AND Description=N'$env:SR_TEST_AUDIT_MARKER';"}
            $null=SqlValue "DELETE FROM dbo.Blocks WHERE SiteId=$env:SR_TEST_SITE AND Name LIKE N'$blockPrefix%';"
            if($createdFixture -eq '1'){
                $null=SqlValue "DELETE ur FROM dbo.UserRoles ur JOIN dbo.Users u ON u.UserId=ur.UserId JOIN dbo.Sites s ON s.SiteId=ur.SiteId JOIN dbo.Roles r ON r.RoleId=ur.RoleId WHERE u.Username='ornek-yonetici-01' AND s.Code='DEMO-03' AND r.Code='SiteAdministrator';"
            }
        }
    }
    elseif($CaptureDirectory){
        & node tests/Capture-WebScreens.cjs $CaptureDirectory
        if($LASTEXITCODE){throw 'Tarayıcı doğrulaması başarısız.'}
    }
    if($Accessibility){
        if(!$CaptureDirectory -or !$env:SMARTRESIDENCE_AXE){throw 'Erişilebilirlik için kanıt dizini ve SMARTRESIDENCE_AXE gerekir.'}
        & node tests/Check-Accessibility.cjs $CaptureDirectory
        if($LASTEXITCODE){throw 'Erişilebilirlik doğrulaması başarısız.'}
    }
}
finally {
    if(!$process.HasExited){$process.Kill($true);$process.WaitForExit()}
    foreach($key in @('ConnectionStrings__SmartResidence','Database__ApplicationRolePassword','Demo__AdminPassword','Demo__ResidentPassword',
        'Documents__Root','SR_TEST_DOCUMENTS','SR_TEST_CONTRACTS','SR_TEST_PHOTO_REQUEST','SR_TEST_OTHER_PHOTO_REQUEST','SR_TEST_STAFF_REQUEST',
        'SR_TEST_NEWS','SR_TEST_MANAGED_RESIDENT','SR_TEST_MANAGING_ADMIN','SR_TEST_SETTINGS','SR_TEST_AUDIT_MARKER','SR_TEST_LOCALIZATION')){
        [Environment]::SetEnvironmentVariable($key,$null,'Process')
    }
    if(Test-Path ($log+'.err')){Get-Content ($log+'.err') -Tail 18}
    if(Test-Path ($log+'.out')){Get-Content ($log+'.out') -Tail 18 | Where-Object {$_ -notmatch 'ConnectionString|password'}}
}
