# Thesis build script - uses the bundled portable MiKTeX 26.5 (verified toolchain)
# Usage:  .\build.ps1            full 4-step build
#         .\build.ps1 -Clean     clean aux files first
param([switch]$Clean)

# MiKTeX writes benign warnings ("running with elevated privileges", "not checked
# for updates") to stderr; keep Continue so native-command stderr is not fatal.
$ErrorActionPreference = 'Continue'
$mp = 'E:\citylearn-work\.tools\miktex-portable\texmfs\install\miktex\bin\x64'
if (-not (Test-Path "$mp\xelatex.exe")) { throw "Portable MiKTeX not found: $mp" }
Set-Location $PSScriptRoot

if ($Clean) {
    Remove-Item main.aux,main.bbl,main.bcf,main.blg,main.log,main.out,main.toc,main.run.xml -Force -ErrorAction SilentlyContinue
    Remove-Item contents\*.aux -Force -ErrorAction SilentlyContinue
    Write-Host '[clean] aux files removed' -ForegroundColor Yellow
}

$cmds = @(
    @{ n = 'xelatex #1 (emit .bcf)';        e = 'xelatex.exe'; a = @('-interaction=nonstopmode','-file-line-error','main.tex') },
    @{ n = 'biber (bibliography)';          e = 'biber.exe';   a = @('main') },
    @{ n = 'xelatex #2 (resolve cites)';    e = 'xelatex.exe'; a = @('-interaction=nonstopmode','-file-line-error','main.tex') },
    @{ n = 'xelatex #3 (stable refs)';      e = 'xelatex.exe'; a = @('-interaction=nonstopmode','-file-line-error','main.tex') }
)

$i = 0
foreach ($c in $cmds) {
    $i++
    Write-Host "[$i/4] $($c.n)" -ForegroundColor Cyan
    & "$mp\$($c.e)" @($c.a) *> "build_step$i.log"
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        Write-Host "[FAIL] step $i exit=$code - see build_step$i.log" -ForegroundColor Red
        exit $code
    }
}

$m = Select-String -Path main.log -Pattern 'Output written on main\.pdf \((\d+) pages\)' -ErrorAction SilentlyContinue
if ($m) {
    $pages = $m.Matches[-1].Groups[1].Value
    $err = (Select-String -Path main.log -Pattern '^!' -ErrorAction SilentlyContinue | Measure-Object).Count
    Write-Host "[OK] main.pdf - $pages pages, $err error(s)" -ForegroundColor Green
} else {
    Write-Host '[OK] built, but page count not parsed from main.log' -ForegroundColor Yellow
}
