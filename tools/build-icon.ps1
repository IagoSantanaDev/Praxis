[CmdletBinding()]
param(
    [string]$SourcePng,
    [string]$OutputIco,
    [string]$OutputPng32,
    [int[]]$Sizes = @(16, 24, 32, 48, 64, 128, 256)
)

# Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$defaultV3Source = Join-Path $projectRoot 'assets\icon.png'
$defaultV3Output = Join-Path $projectRoot 'assets\icon.ico'
$defaultV3Png32 = Join-Path $projectRoot 'assets\icon-32.png'

if (-not $SourcePng)      { $SourcePng = $defaultV3Source }
if (-not $OutputIco)      { $OutputIco = $defaultV3Output }
if (-not $OutputPng32)    { $OutputPng32 = $defaultV3Png32 }

# Sem assets\icon.png no repositório, o caminho é gerar os dois artefatos a
# partir do .ico que já existe: o PNG de 32x32 que a interface embute e o .ico
# de tamanhos múltiplos que o executável usa.
$sourceIsIco = $false
if (-not (Test-Path -LiteralPath $SourcePng)) {
    if (Test-Path -LiteralPath $OutputIco) {
        Write-Host "assets\icon.png ausente: extraindo do .ico existente em $OutputIco" -ForegroundColor Cyan
        $sourceIsIco = $true
    }
    else {
        throw "Nem a fonte PNG nem o .ico de origem existem. Coloque assets\icon.png (fonte) ou assets\icon.ico (origem) antes de executar: $SourcePng"
    }
}

function Ensure-ParentDirectory([string]$path) {
    $dir = Split-Path -Parent $path
    if (-not [string]::IsNullOrWhiteSpace($dir) -and -not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}

Ensure-ParentDirectory $OutputPng32
Ensure-ParentDirectory $OutputIco

Add-Type -AssemblyName System.Drawing

function Get-Frame32FromIco([string]$icoPath, [string]$pngPath) {
    $bytes = [System.IO.File]::ReadAllBytes($icoPath)
    if ([BitConverter]::ToUInt16($bytes, 0) -ne 0 -or [BitConverter]::ToUInt16($bytes, 2) -ne 1) {
        throw "Arquivo não parece um .ico do tipo 1: $icoPath"
    }
    $count = [BitConverter]::ToUInt16($bytes, 4)
    for ($i = 0; $i -lt $count; $i++) {
        $entry = 6 + 16 * $i
        $width = $bytes[$entry]; if ($width -eq 0) { $width = 256 }
        $height = $bytes[$entry + 1]; if ($height -eq 0) { $height = 256 }
        if ($width -ne 32 -or $height -ne 32) { continue }

        $length = [BitConverter]::ToUInt32($bytes, $entry + 8)
        $offset = [BitConverter]::ToUInt32($bytes, $entry + 12)
        $png = New-Object byte[] $length
        [Array]::Copy($bytes, $offset, $png, 0, $length)
        [System.IO.File]::WriteAllBytes($pngPath, $png)
        return $png.Length
    }
    throw "Nenhum quadro 32x32 encontrado em $icoPath"
}

if ($sourceIsIco) {
    $written = Get-Frame32FromIco $OutputIco $OutputPng32
    Write-Host "PNG 32x32 gerado em $OutputPng32 ($written bytes)" -ForegroundColor Green
    Write-Host "O .ico em $OutputIco foi mantido sem alteracao." -ForegroundColor Green
    return
}

$resolvedSource = (Resolve-Path -LiteralPath $SourcePng).Path
Write-Host "Gerando ícone em $OutputIco a partir de $resolvedSource" -ForegroundColor Cyan

if ($Sizes.Count -eq 0) {
    throw 'Informe ao menos um tamanho para o arquivo ICO.'
}
foreach ($size in $Sizes) {
    if ($size -lt 1 -or $size -gt 256) {
        throw "Tamanho ICO inválido: $size. Os tamanhos permitidos vão de 1 a 256."
    }
}
if (@($Sizes | Select-Object -Unique).Count -ne $Sizes.Count) {
    throw 'A lista -Sizes não pode conter tamanhos duplicados.'
}

function New-ResizedBitmap([System.Drawing.Image]$source, [int]$size) {
    $resized = New-Object System.Drawing.Bitmap($size, $size)
    $graphics = $null
    try {
        $graphics = [System.Drawing.Graphics]::FromImage($resized)
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
        $graphics.Clear([System.Drawing.Color]::Transparent)
        $graphics.DrawImage($source, 0, 0, $size, $size)
        return $resized
    }
    catch {
        $resized.Dispose()
        throw
    }
    finally {
        if ($graphics) {
            $graphics.Dispose()
        }
    }
}

function Convert-BitmapToPngBytes([System.Drawing.Bitmap]$bitmap) {
    $stream = New-Object System.IO.MemoryStream
    try {
        $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
        return ,$stream.ToArray()
    }
    finally {
        $stream.Dispose()
    }
}

$sourceImage = [System.Drawing.Image]::FromFile($resolvedSource)
try {
    # O PNG da interface não depende de -Sizes, que controla apenas os quadros ICO.
    $bitmap32 = New-ResizedBitmap $sourceImage 32
    try {
        $png32 = Convert-BitmapToPngBytes $bitmap32
        [System.IO.File]::WriteAllBytes($OutputPng32, $png32)
    }
    finally {
        $bitmap32.Dispose()
    }
    Write-Host "PNG 32x32 gerado em $OutputPng32" -ForegroundColor Green

    $frames = @()
    foreach ($size in $Sizes) {
        $frame = New-ResizedBitmap $sourceImage $size
        try {
            $frames += [pscustomobject]@{
                Size = $size
                Bytes = Convert-BitmapToPngBytes $frame
            }
        }
        finally {
            $frame.Dispose()
        }
    }

    $icoStream = New-Object System.IO.MemoryStream
    $writer = New-Object System.IO.BinaryWriter($icoStream)
    try {
        $writer.Write([UInt16]0)
        $writer.Write([UInt16]1)
        $writer.Write([UInt16]$frames.Count)

        $imageOffset = 6 + (16 * $frames.Count)
        foreach ($frame in $frames) {
            $dimension = if ($frame.Size -eq 256) { [byte]0 } else { [byte]$frame.Size }
            $writer.Write($dimension)
            $writer.Write($dimension)
            $writer.Write([byte]0)
            $writer.Write([byte]0)
            $writer.Write([UInt16]1)
            $writer.Write([UInt16]32)
            $writer.Write([UInt32]$frame.Bytes.Length)
            $writer.Write([UInt32]$imageOffset)
            $imageOffset += $frame.Bytes.Length
        }
        foreach ($frame in $frames) {
            $writer.Write([byte[]]$frame.Bytes)
        }
        $icoBytes = $icoStream.ToArray()
    }
    finally {
        $writer.Dispose()
        $icoStream.Dispose()
    }
    [System.IO.File]::WriteAllBytes($OutputIco, $icoBytes)
}
finally {
    $sourceImage.Dispose()
}

Write-Host "Ícone gerado com sucesso em $OutputIco" -ForegroundColor Green
