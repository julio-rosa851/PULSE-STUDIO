param(
  [string]$ArchivePath = (Join-Path $PSScriptRoot "..\pulse-studio-nextjs.zip"),
  [string]$OutputPath = (Join-Path $env:TEMP "pulse-studio-starter-inspection")
)

$ErrorActionPreference = "Stop"

$archive = (Resolve-Path $ArchivePath).Path
$destination = [System.IO.Path]::GetFullPath($OutputPath)

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (Test-Path $destination) {
  throw "A pasta de inspeção já existe: $destination. Remova-a manualmente ou informe outro OutputPath."
}

New-Item -ItemType Directory -Path $destination | Out-Null
$rootPrefix = $destination.TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
$zip = [System.IO.Compression.ZipFile]::OpenRead($archive)

try {
  $entries = @($zip.Entries)
  Write-Output "ARQUIVO: $archive"
  Write-Output "SHA256: $((Get-FileHash -Algorithm SHA256 $archive).Hash)"
  Write-Output "TOTAL DE ENTRADAS: $($entries.Count)"
  Write-Output ""
  Write-Output "ESTRUTURA DO ZIP:"

  foreach ($entry in $entries) {
    Write-Output (" - " + $entry.FullName)
  }

  foreach ($entry in $entries) {
    $relative = $entry.FullName.Replace('/', [System.IO.Path]::DirectorySeparatorChar)
    if ([System.IO.Path]::IsPathRooted($relative) -or $relative -match '(^|\\)\.\.(\\|$)') {
      throw "Caminho inseguro detectado no ZIP: $($entry.FullName)"
    }

    $target = [System.IO.Path]::GetFullPath((Join-Path $destination $relative))
    if (-not $target.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
      throw "Entrada tenta sair da pasta temporária: $($entry.FullName)"
    }

    if ([string]::IsNullOrEmpty($entry.Name)) {
      New-Item -ItemType Directory -Force -Path $target | Out-Null
    } else {
      $parent = Split-Path -Parent $target
      New-Item -ItemType Directory -Force -Path $parent | Out-Null
      [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $false)
    }
  }
}
finally {
  $zip.Dispose()
}

Write-Output ""
Write-Output "ARQUIVOS DE ENTRADA ENCONTRADOS:"
Get-ChildItem -Path $destination -Recurse -File |
  Where-Object { $_.Name -in @("package.json", "next.config.js", "next.config.mjs", "next.config.ts", "page.tsx", "page.jsx", "index.tsx", "index.jsx") } |
  ForEach-Object { Write-Output (" - " + $_.FullName.Substring($destination.Length + 1)) }

Write-Output ""
Write-Output "INSPEÇÃO CONCLUÍDA. Nenhum arquivo do repositório foi sobrescrito."
Write-Output "Pasta temporária: $destination"
