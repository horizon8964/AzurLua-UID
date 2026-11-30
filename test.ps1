param([Parameter(Mandatory=$true)][string]$LoaderRoot)
$ErrorActionPreference='Stop'
$env:AZURLUA_LOADER_ROOT=[IO.Path]::GetFullPath($LoaderRoot)
Set-Location -LiteralPath $PSScriptRoot
foreach($file in @(Get-ChildItem -LiteralPath tests -Filter '*tests.py')){python $file.FullName;if($LASTEXITCODE -ne 0){throw ('Test failed: '+$file.Name)}}
