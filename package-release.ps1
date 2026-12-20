param(
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"

$ApiDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$DistDir = Join-Path $ApiDir "dist"
$StagingDir = Join-Path $DistDir "focusadapt-api-release"
$ZipPath = Join-Path $DistDir "focusadapt-api-release.zip"

Push-Location $ApiDir
try {
    if (-not $SkipBuild) {
        Write-Host "==> Compilando FocusAdapt API (Maven package)..." -ForegroundColor Cyan
        & ".\mvnw.cmd" clean package -DskipTests
        if ($LASTEXITCODE -ne 0) {
            throw "Falha ao compilar o projeto com Maven (codigo $LASTEXITCODE)."
        }
    }

    $JarFile = Get-ChildItem -Path (Join-Path $ApiDir "target") -Filter "*.jar" |
        Where-Object { $_.Name -notlike "*.original" } |
        Select-Object -First 1

    if (-not $JarFile) {
        throw "Nenhum arquivo .jar executavel encontrado em target/. Execute sem -SkipBuild."
    }

    Write-Host "==> Preparando diretorio de release em $StagingDir..." -ForegroundColor Cyan
    if (Test-Path $StagingDir) {
        Remove-Item -Recurse -Force $StagingDir
    }
    if (Test-Path $ZipPath) {
        Remove-Item -Force $ZipPath
    }
    New-Item -ItemType Directory -Path $StagingDir -Force | Out-Null

    Copy-Item $JarFile.FullName (Join-Path $StagingDir "app.jar")
    Copy-Item -Recurse (Join-Path $ApiDir "badge-icons") (Join-Path $StagingDir "badge-icons")
    Copy-Item (Join-Path $ApiDir ".env.prod.example") (Join-Path $StagingDir ".env.prod.example")
    Copy-Item (Join-Path $ApiDir "compose.release.yaml") (Join-Path $StagingDir "compose.yaml")
    Copy-Item (Join-Path $ApiDir "run-prod.sh") (Join-Path $StagingDir "run-prod.sh")
    Copy-Item (Join-Path $ApiDir "run-prod.bat") (Join-Path $StagingDir "run-prod.bat")
    Copy-Item (Join-Path $ApiDir "DEPLOY.md") (Join-Path $StagingDir "DEPLOY.md")

    Write-Host "==> Gerando arquivo ZIP em $ZipPath..." -ForegroundColor Cyan
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $ZipArchive = [System.IO.Compression.ZipFile]::Open($ZipPath, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        $BaseLen = $StagingDir.TrimEnd('\', '/').Length + 1
        Get-ChildItem -Path $StagingDir -Recurse -File | ForEach-Object {
            $EntryName = $_.FullName.Substring($BaseLen).Replace('\', '/')
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $ZipArchive,
                $_.FullName,
                $EntryName,
                [System.IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    }
    finally {
        $ZipArchive.Dispose()
    }

    $ZipInfo = Get-Item $ZipPath
    $SizeMB = [Math]::Round($ZipInfo.Length / 1MB, 2)
    Write-Host "==> Pacote gerado com sucesso: $($ZipInfo.FullName) ($SizeMB MB)" -ForegroundColor Green
}
finally {
    Pop-Location
}
