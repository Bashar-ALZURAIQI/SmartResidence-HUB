# Yalnızca bu Windows hesabının açabileceği yerel sırlarla web uygulamasını çalıştırır.
[CmdletBinding(DefaultParameterSetName='Run')]
param(
    [Parameter(ParameterSetName='Initialize',Mandatory)][switch]$Initialize,
    [Parameter(ParameterSetName='Accounts',Mandatory)][switch]$ShowDemoAccounts,
    [ValidateRange(1024,65535)][int]$Port=5094
)
$ErrorActionPreference='Stop'
if(!$IsWindows){throw 'Yerel sır deposu Windows PowerShell 7 ve Windows gerektirir.'}
$root=Split-Path $PSScriptRoot -Parent
$folder=Join-Path $root 'submission-local'
$credentialFile=Join-Path $folder 'phase4-credentials.clixml'
$connection='Server=.\SQLEXPRESS;Database=SmartResidenceDB;Integrated Security=True;Encrypt=True;TrustServerCertificate=True'

function New-Secret([int]$Size) {
    $text=[Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes($Size))+'Aa!'
    ConvertTo-SecureString -String $text -AsPlainText -Force
}
function Reveal($credential) { $credential.GetNetworkCredential().Password }
function Read-LocalCredentials {
    if(!(Test-Path -LiteralPath $credentialFile)){throw 'Önce -Initialize çalıştırın.'}
    Import-Clixml -LiteralPath $credentialFile
}
if($ShowDemoAccounts) {
    $secrets=Read-LocalCredentials
    foreach($account in @($secrets.Admin,$secrets.Resident)) {
        "{0}: {1}" -f $account.UserName,(Reveal $account)
    }
    return
}

Push-Location -LiteralPath $root
$previous=@{}
$keys=@('ConnectionStrings__SmartResidence','Database__ApplicationRolePassword','Demo__AdminPassword','Demo__ResidentPassword','ASPNETCORE_URLS','ASPNETCORE_ENVIRONMENT')
foreach($key in $keys){$previous[$key]=[Environment]::GetEnvironmentVariable($key,'Process')}
try {
    $env:ConnectionStrings__SmartResidence=$connection
    $env:ASPNETCORE_ENVIRONMENT='Development'
    $env:ASPNETCORE_URLS="http://127.0.0.1:$Port"
    if($Initialize) {
        if(Test-Path -LiteralPath $credentialFile){$secrets=Read-LocalCredentials}
        else {
            [IO.Directory]::CreateDirectory($folder)|Out-Null
            $secrets=@{
                Role=[PSCredential]::new('SmartResidenceWeb',(New-Secret 36))
                Admin=[PSCredential]::new('ornek-yonetici-01',(New-Secret 18))
                Resident=[PSCredential]::new('ornek-sakin-01-1',(New-Secret 18))
            }
            $secrets|Export-Clixml -LiteralPath $credentialFile
        }
        $env:Database__ApplicationRolePassword=Reveal $secrets.Role
        $env:Demo__AdminPassword=Reveal $secrets.Admin
        $env:Demo__ResidentPassword=Reveal $secrets.Resident
        & sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -d SmartResidenceDB -i database/apply-phase-4.sql
        if($LASTEXITCODE){throw 'Web SQL kurulumu başarısız.'}
        & dotnet run --no-restore --no-launch-profile --project src/SmartResidence.Web -- --hazirla
        if($LASTEXITCODE){throw 'Yerel hesap kurulumu başarısız.'}
        'Yerel hesaplar hazır. Parolaları yalnızca kendi konsolunuzda -ShowDemoAccounts ile görüntüleyin.'
    }
    else {
        $secrets=Read-LocalCredentials
        $env:Database__ApplicationRolePassword=Reveal $secrets.Role
        & dotnet run --no-restore --no-launch-profile --project src/SmartResidence.Web
        if($LASTEXITCODE){throw 'Yerel web uygulaması başlatılamadı.'}
    }
}
finally {
    foreach($key in $keys){[Environment]::SetEnvironmentVariable($key,$previous[$key],'Process')}
    Pop-Location
}
