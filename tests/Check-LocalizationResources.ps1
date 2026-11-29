# Arayüz kaynak kümesini ve statik anahtar başvurularını denetler.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$web=Join-Path $root 'src/SmartResidence.Web'
$keys=@{}
foreach($culture in @('tr-TR','en-US','ar-EG')){
    $suffix=if($culture -eq 'tr-TR'){''}else{".$culture"}
    $path=Join-Path $web "Resources/UiText$suffix.resx"
    [xml]$resource=[IO.File]::ReadAllText($path)
    $set=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach($item in $resource.root.data){
        if(!$set.Add($item.name) -or [string]::IsNullOrWhiteSpace($item.value)){
            throw "Yinelenen veya boş kaynak: $culture $($item.name)"
        }
    }
    $keys[$culture]=$set
}
foreach($culture in @('en-US','ar-EG')){
    if(!$keys[$culture].SetEquals($keys['tr-TR'])){throw "Kaynak anahtarları farklı: $culture"}
}

$rules=@(
    @{Path=(Join-Path $web 'Pages'); Include=@('*.cshtml'); Pattern='\bL\["([^"]+)"'},
    @{Path=(Join-Path $web 'Pages'); Include=@('*.cs'); Pattern='(?:UiText\.Message\(\s*\w+\s*,\s*|ModelState\.AddModelError\(\s*""\s*,\s*|Notice\s*=\s*|ErrorMessage\s*=\s*)"([^"]+)"'},
    @{Path=(Join-Path $root 'database/procedures'); Include=@('*.sql'); Pattern='(?i)\bAS\s+\[(?!__)([^\]]+)\]'}
)
$missing=@(foreach($rule in $rules){
    foreach($file in Get-ChildItem -LiteralPath $rule.Path -Include $rule.Include -File -Recurse){
        foreach($match in [regex]::Matches([IO.File]::ReadAllText($file.FullName),$rule.Pattern)){
            $key=$match.Groups[1].Value
            if(!$keys['tr-TR'].Contains($key)){"$($file.Name): $key"}
        }
    }
})
if($missing.Count){throw ($missing -join [Environment]::NewLine)}
"PASS: Üç dilde $($keys['tr-TR'].Count) kaynak anahtarı, Razor ve SQL başlıkları eşleşiyor."
