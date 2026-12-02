# Çalışan yalıtılmış uygulama üzerinde çoklu yönetici HTTP ve yetki testleri.
param([int]$Port=5098,[string]$Database='SmartResidenceDB_Isolated_OpenCodeAdmin')
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Net.Http
$root=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $root
$base=[uri]"http://127.0.0.1:$Port"
$credentials=Join-Path $root "submission-local/$Database/phase5-credentials.clixml"
if(!(Test-Path -LiteralPath $credentials)){throw 'Yerel hesap dosyası bulunamadı; önce START.cmd çalıştırın.'}
$stored=Import-Clixml -LiteralPath $credentials
function Password([string]$name){$stored[$name].GetNetworkCredential().Password}
function New-Session {
    $handler=[Net.Http.HttpClientHandler]::new()
    $handler.AllowAutoRedirect=$false
    $handler.UseProxy=$false
    $handler.UseCookies=$true
    $handler.CookieContainer=[Net.CookieContainer]::new()
    $client=[Net.Http.HttpClient]::new($handler)
    $client.BaseAddress=$base
    $client.Timeout=[TimeSpan]::FromSeconds(60)
    $client
}
function Send($client,$path,$fields=$null) {
    if($null -eq $fields){$response=$client.GetAsync($path).GetAwaiter().GetResult()}
    else {
        $pairs=[Collections.Generic.List[Collections.Generic.KeyValuePair[string,string]]]::new()
        foreach($entry in $fields.GetEnumerator()){
            foreach($value in @($entry.Value)){$pairs.Add([Collections.Generic.KeyValuePair[string,string]]::new([string]$entry.Key,[string]$value))}
        }
        $content=[Net.Http.FormUrlEncodedContent]::new($pairs)
        $response=$client.PostAsync($path,$content).GetAwaiter().GetResult()
    }
    try {
        [pscustomobject]@{Status=[int]$response.StatusCode; Text=$response.Content.ReadAsStringAsync().GetAwaiter().GetResult();
            Location=[string]$response.Headers.Location; NoStore=$response.Headers.CacheControl.NoStore}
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
function Login($client,$username,$password) {
    $page=Send $client '/Account/Login'
    Send $client '/Account/Login' @{Username=$username;Password=$password;__RequestVerificationToken=(Token $page)}
}
function SqlValue($query) {
    $out=& sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -d $Database -h -1 -W -Q ("SET NOCOUNT ON; "+$query)
    if($LASTEXITCODE){throw 'Doğrulama SQL sorgusu başarısız.'}
    (($out -join '') -replace '\s+$','').Trim()
}
function Text($page){[Net.WebUtility]::HtmlDecode($page.Text)}

$nur=SqlValue "SELECT SiteId FROM dbo.Sites WHERE Code=N'NUR-01';"
$selam=SqlValue "SELECT SiteId FROM dbo.Sites WHERE Code=N'SELAM-01';"
$nur1=SqlValue "SELECT UserId FROM dbo.Users WHERE Username=N'nur-yonetici-01';"
$nur2=SqlValue "SELECT UserId FROM dbo.Users WHERE Username=N'nur-yonetici-02';"
$selam1=SqlValue "SELECT UserId FROM dbo.Users WHERE Username=N'selam-yonetici-01';"
if($nur -notmatch '^\d+$' -or $selam -notmatch '^\d+$' -or $nur1 -notmatch '^\d+$' -or $selam1 -notmatch '^\d+$'){
    throw 'Çoklu yönetici sentetik verisi eksik.'
}
$newUser='test-web-'+[Guid]::NewGuid().ToString('N').Substring(0,8)
$secondUser='test-web-'+[Guid]::NewGuid().ToString('N').Substring(0,8)
$newPassword='Synthetic-'+[Guid]::NewGuid().ToString('N')+'!aA1'
$secondPassword='Another-'+[Guid]::NewGuid().ToString('N')+'!aA1'
$thirdPassword='Third-'+[Guid]::NewGuid().ToString('N')+'!aA1'

try {
    $anon=New-Session
    Verify ((Send $anon '/Admin/Administrators').Status -eq 302) 'Oturumsuz yönetici ekranı girişe yönlendirilir'

    $resident=New-Session
    $residentLogin=Login $resident 'ornek-sakin-01-1' (Password 'Resident')
    Verify ($residentLogin.Status -eq 302) 'Sakin hesabıyla giriş'
    Verify ((Send $resident "/Admin/Administrators?siteId=$nur").Status -eq 302) 'Sakin yönetici ekranına erişemez'

    $nurClient=New-Session
    $selamClient=New-Session
    $nur2Client=New-Session
    $selam2Client=New-Session
    Verify ((Login $nurClient 'nur-yonetici-01' (Password 'NurAdmin1')).Status -eq 302) 'Nur yöneticisi 01 girişi'
    Verify ((Login $nur2Client 'nur-yonetici-02' (Password 'NurAdmin2')).Status -eq 302) 'Nur yöneticisi 02 girişi'
    Verify ((Login $selamClient 'selam-yonetici-01' (Password 'SelamAdmin1')).Status -eq 302) 'Selam yöneticisi 01 girişi'
    Verify ((Login $selam2Client 'selam-yonetici-02' (Password 'SelamAdmin2')).Status -eq 302) 'Selam yöneticisi 02 girişi'

    $page=Send $nurClient "/Admin/Administrators?siteId=$nur"
    Verify ($page.Status -eq 200 -and $page.NoStore) 'Yönetici listesi ve önbellek koruması'
    Verify ((Text $page).Contains('nur-yonetici-01') -and (Text $page).Contains('nur-yonetici-02')) 'Nur yöneticileri kendi listesinde'
    Verify (!(Text $page).Contains('selam-yonetici-01')) 'Nur listesi Selam yöneticisini göstermez'

    $other=Send $nurClient "/Admin/Administrators?siteId=$selam"
    Verify ($other.Status -eq 302 -and $other.Location -like '*Denied*') 'Başka sitenin listesi sorgusu reddi'
    $other=Send $selamClient "/Admin/Administrators?siteId=$nur"
    Verify ($other.Status -eq 302 -and $other.Location -like '*Denied*') 'Ters yön site sorgusu reddi'
    Verify ((Send $nurClient "/Admin/Administrators?siteId=$nur" @{Operation='create';Username='x'}).Status -eq 400) 'CSRF belirteci olmadan form reddi'
    $missing=Send $nurClient "/Admin/Administrators?siteId=$nur" @{Operation='update';Id=$selam1;Username='selam-yonetici-01';Active='true';__RequestVerificationToken=(Token $page)}
    $missingText=Text $missing
    Verify ($missing.Status -eq 200 -and $missingText.Contains('Bu işlem için yetkiniz yok.')) 'Site dışı yönetici güncellemesi reddi'
    Verify ((SqlValue "SELECT Username FROM dbo.Users WHERE UserId=$selam1;") -eq 'selam-yonetici-01') 'Reddedilen güncelleme veriyi değiştirmez'

    $self=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$nur1" @{Operation='update';Id=$nur1;Username='nur-yonetici-01';Active='true';__RequestVerificationToken=(Token $page)}
    Verify ($self.Status -eq 200 -and (Text $self).Contains('Kendi yönetici hesabınızı bu ekrandan değiştiremezsiniz.')) 'Kendi hesabını güncelleme reddi'

    $created=Send $nurClient "/Admin/Administrators?siteId=$nur" @{
        Operation='create';Username=$newUser;Active='true';NewPassword=$newPassword;RepeatPassword=$newPassword;
        SelectedSiteIds=$nur;__RequestVerificationToken=(Token $page)
    }
    Verify ($created.Status -eq 302 -and $created.Location -notlike '*Denied*') 'Yönetici arayüzden oluşturuldu'
    $newId=SqlValue "SELECT UserId FROM dbo.Users WHERE Username=N'$newUser';"
    Verify ($newId -match '^\d+$' -and (SqlValue "SELECT CASE WHEN ResidentId IS NULL THEN 1 ELSE 0 END FROM dbo.Users WHERE UserId=$newId;") -eq '1') 'Yeni yönetici sakin hesabına bağlanmadı'
    Verify ((SqlValue "SELECT COUNT(*) FROM dbo.UserRoles WHERE UserId=$newId AND SiteId=$nur AND RoleId=(SELECT RoleId FROM dbo.Roles WHERE Code=N'SiteAdministrator');") -eq '1') 'Yeni yöneticiye site yetkisi atandı'
    Verify ((SqlValue "SELECT COUNT(*) FROM dbo.AuditLogs WHERE EntityType=N'Administrator' AND EntityId=$newId AND ActionCode=N'Create';") -eq '1') 'Yönetici oluşturma denetim kaydı'
    Verify ((SqlValue "SELECT COUNT(*) FROM dbo.Users WHERE UserId=$newId AND PasswordHash=N'$newPassword';") -eq '0') 'Parola düz metin saklanmaz'

    $searched=Send $nurClient "/Admin/Administrators?siteId=$nur&search=test-web"
    Verify ($searched.Status -eq 200 -and (Text $searched).Contains($newUser) -and !(Text $searched).Contains('nur-yonetici-02')) 'Arama filtresi kapsamlı çalışır'
    $injected=Send $nurClient ("/Admin/Administrators?siteId=$nur&search="+[uri]::EscapeDataString("' OR 1=1--"))
    Verify ($injected.Status -eq 200 -and (Text $injected).Contains('Yönetici listesi')) 'SQL özel karakterli arama güvenli'

    $null=SqlValue "INSERT dbo.UserRoles(UserId,SiteId,RoleId) SELECT $newId,$selam,RoleId FROM dbo.Roles WHERE Code=N'SiteAdministrator';"
    $newClient=New-Session
    Verify ((Login $newClient $newUser $newPassword).Status -eq 302) 'Yeni yönetici kendi parolasıyla giriş yapar'
    Verify ((Send $newClient "/Admin/Administrators?siteId=$nur").Status -eq 200) 'Yeni yönetici kendi sitesine erişir'
    $multiPage=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$newId"
    Verify ($multiPage.Status -eq 200 -and (Text $multiPage).Contains('Bu hesap birden fazla siteyi yönetiyor.')) 'Çok siteli hesap uyarısı'
    $multiUpdate=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$newId" @{Operation='update';Id=$newId;Username=($newUser+'-x');Active='true';__RequestVerificationToken=(Token $multiPage)}
    Verify ($multiUpdate.Status -eq 200 -and (Text $multiUpdate).Contains('Bu işlem için yetkiniz yok.')) 'Çok siteli hesap kimlik değişikliği reddi'
    Verify ((SqlValue "SELECT Username FROM dbo.Users WHERE UserId=$newId;") -eq $newUser) 'Çok siteli ret veriyi değiştirmez'

    $escalate=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$newId" @{Operation='grant';Id=$newId;GrantSiteId=$selam;__RequestVerificationToken=(Token $multiPage)}
    Verify ($escalate.Status -eq 200 -and (Text $escalate).Contains('Bu işlem için yetkiniz yok.')) 'Yetkisiz site yetkisi ekleme reddi'

    $revoke=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$newId" @{Operation='revoke';Id=$newId;RevokeSiteId=$nur;__RequestVerificationToken=(Token $multiPage)}
    Verify ($revoke.Status -eq 302) 'Çok siteli hesabın tek site yetkisi kaldırıldı'
    Verify ((SqlValue "SELECT COUNT(*) FROM dbo.UserRoles WHERE UserId=$newId AND SiteId=$nur;") -eq '0') 'Kaldırılan yetki SQL tarafından silindi'
    Verify ((SqlValue "SELECT COUNT(*) FROM dbo.AuditLogs WHERE EntityType=N'Administrator' AND EntityId=$newId AND ActionCode=N'SiteRevoke';") -eq '1') 'Site yetkisi kaldırma denetim kaydı'
    $stale=Send $newClient "/Admin/Administrators?siteId=$nur"
    Verify ($stale.Status -eq 302 -and $stale.Location -like '*Login*') 'Yetki değişikliği eski oturumu sonlandırdı'

    $second=Send $nurClient "/Admin/Administrators?siteId=$nur" @{
        Operation='create';Username=$secondUser;Active='true';NewPassword=$secondPassword;RepeatPassword=$secondPassword;
        SelectedSiteIds=$nur;__RequestVerificationToken=(Token $page)
    }
    Verify ($second.Status -eq 302) 'İkinci test yöneticisi oluşturuldu'
    $secondId=SqlValue "SELECT UserId FROM dbo.Users WHERE Username=N'$secondUser';"
    $secondPage=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$secondId"
    $last=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$secondId" @{Operation='revoke';Id=$secondId;RevokeSiteId=$nur;__RequestVerificationToken=(Token $secondPage)}
    Verify ($last.Status -eq 200 -and (Text $last).Contains('Hesabın son site yetkisi kaldırılamaz; hesabı pasife alın.')) 'Son site yetkisi kaldırma reddi'
    Verify ((SqlValue "SELECT COUNT(*) FROM dbo.UserRoles WHERE UserId=$secondId AND SiteId=$nur;") -eq '1') 'Son yetki reddi veriyi korur'

    $oldHash=SqlValue "SELECT PasswordHash FROM dbo.Users WHERE UserId=$secondId;"
    $reset=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$secondId" @{
        Operation='update';Id=$secondId;Username=$secondUser;Active='true';
        NewPassword=$thirdPassword;RepeatPassword=$thirdPassword;
        __RequestVerificationToken=(Token $secondPage)
    }
    Verify ($reset.Status -eq 302) 'Yönetici parolası sıfırlandı'
    Verify ($oldHash -ne (SqlValue "SELECT PasswordHash FROM dbo.Users WHERE UserId=$secondId;")) 'Parola karması değişti'
    Start-Sleep -Seconds 62
    $oldLogin=Login (New-Session) $secondUser $secondPassword
    Verify ($oldLogin.Status -eq 200) 'Eski parola reddedildi'
    $newLogin=Login (New-Session) $secondUser $thirdPassword
    Verify ($newLogin.Status -eq 302) 'Yeni parola kabul edildi'

    $secondPage=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$secondId"
    $deactivated=Send $nurClient "/Admin/Administrators?siteId=$nur&id=$secondId" @{Operation='update';Id=$secondId;Username=$secondUser;Active='false';__RequestVerificationToken=(Token $secondPage)}
    Verify ($deactivated.Status -eq 302 -and (SqlValue "SELECT CASE WHEN IsActive=0 THEN 1 ELSE 0 END FROM dbo.Users WHERE UserId=$secondId;") -eq '1') 'Yönetici hesabı pasife alındı'
    Verify ((Login (New-Session) $secondUser $thirdPassword).Status -eq 200) 'Pasif yönetici giriş yapamaz'

    $history=Send $nurClient "/Admin/Administrators?siteId=$nur"
    $historyText=Text $history
    Verify ($historyText.Contains('Yönetici oluşturma') -and $historyText.Contains('Site yetkisi kaldırma') -and $historyText.Contains('Parola sıfırlama')) 'Yönetici işlem geçmişi görünür'

    Verify ((Send $nur2Client "/Admin/Administrators?siteId=$nur").Status -eq 200) 'İkinci Nur yöneticisi listeye erişir'
    Verify ((Send $selam2Client "/Admin/Administrators?siteId=$selam").Status -eq 200) 'İkinci Selam yöneticisi listeye erişir'

    $langPage=Send $nurClient "/Admin/Administrators?siteId=$nur"
    $lang=Send $nurClient '/Account/Language' @{culture='ar-EG';returnUrl="/Admin/Administrators?siteId=$nur";__RequestVerificationToken=(Token $langPage)}
    $arabic=Send $nurClient "/Admin/Administrators?siteId=$nur"
    Verify ($lang.Status -eq 302 -and $arabic.Text.Contains('dir="rtl"') -and (Text $arabic).Contains('حسابات المديرين')) 'Arapça arayüz ve RTL yönü'
    $lang=Send $nurClient '/Account/Language' @{culture='en-US';returnUrl="/Admin/Administrators?siteId=$nur";__RequestVerificationToken=(Token $arabic)}
    $english=Send $nurClient "/Admin/Administrators?siteId=$nur"
    Verify ($lang.Status -eq 302 -and (Text $english).Contains('Administrator accounts') -and $english.Text.Contains('dir="ltr"')) 'İngilizce arayüz'
    $null=Send $nurClient '/Account/Language' @{culture='tr-TR';returnUrl="/Admin/Administrators?siteId=$nur";__RequestVerificationToken=(Token $english)}
}
finally {
    $null=SqlValue "DELETE dbo.AuditLogs WHERE EntityType=N'Administrator' AND EntityId IN (SELECT UserId FROM dbo.Users WHERE Username LIKE N'test-web-%');"
    $null=SqlValue "DELETE dbo.UserRoles WHERE UserId IN (SELECT UserId FROM dbo.Users WHERE Username LIKE N'test-web-%');"
    $null=SqlValue "DELETE dbo.Users WHERE Username LIKE N'test-web-%';"
}
"PASS: Çoklu yönetici HTTP testleri tamamlandı."
