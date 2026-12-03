$count = [int](& git rev-list --count HEAD)
$version = "1.0.$($count + 1)"

$path = Join-Path $PSScriptRoot '..\AddressFormatter.psd1'
Update-ModuleManifest -Path $path -ModuleVersion $version
