# Eski komut yolu yerel CMD akışına yönlenir ve eski parolaları yeniden yüklemez.
[CmdletBinding(DefaultParameterSetName='Run')]
param(
    [Parameter(ParameterSetName='Initialize',Mandatory)][switch]$Initialize,
    [Parameter(ParameterSetName='Accounts',Mandatory)][switch]$ShowDemoAccounts,
    [ValidateRange(1024,65535)][int]$Port=5094
)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if($Port -ne 5094){throw 'Yerel CMD akışı 5094 portunu kullanır.'}
$previous=$env:SMARTRESIDENCE_NO_PAUSE
$env:SMARTRESIDENCE_NO_PAUSE='1'
try {
    if($ShowDemoAccounts){& (Join-Path $root 'ACCOUNTS.cmd')}
    elseif($Initialize){& (Join-Path $root 'START.cmd') -NoBrowser}
    else{& (Join-Path $root 'START.cmd')}
    if($LASTEXITCODE){throw 'Yerel komut başarısız.'}
} finally {
    $env:SMARTRESIDENCE_NO_PAUSE=$previous
}
