$count = [int](& git rev-list --count HEAD)
$version = "1.0.$($count + 1)"

Update-ModuleManifest -Path (Join-Path $PSScriptRoot '..\AddressFormatter.psd1') -ModuleVersion $version