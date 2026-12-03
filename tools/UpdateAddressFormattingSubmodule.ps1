# Address templates and test cases are stored in `subModules\OpenCageData\address-formatting`.
# This folder is a git submodule, which is basically a clone of the repository `https://github.com/OpenCageData/address-formatting`.

do {
    $root = git rev-parse --show-superproject-working-tree 2>$null

    if ($root) {
        Set-Location $root
    }
} while ($root)

$root = git rev-parse --show-toplevel 2>$null

if (-not $root) {
    Write-Warning 'The current directory is not inside a Git repository.'
    return
}

Set-Location $root

if (Test-Path -LiteralPath '.gitmodules') {
    git submodule sync --recursive
    git submodule update --init --recursive --remote --merge
} else {
    Write-Warning 'The top-level repository does not contain a .gitmodules file.'
}