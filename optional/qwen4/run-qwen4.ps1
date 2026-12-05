# Qwen4-35B-A3B launcher per RX 9070 XT (16 GB) + 32 GB RAM, Windows.
# Backend Auto: Vulkan fino a 32K, ROCm oltre (a 64K Vulkan crolla).
# KV q8_0 obbligatoria, single slot (-np 1).
#
# Prerequisiti:
#   - HIP SDK 7.2 installato (C:\Program Files\AMD\ROCm\7.2) per il backend ROCm
#   - modello in D:\models\qwen4\UD-IQ3_S (scaricato con i 2 shard)
#
# Esempi:
#   .\run-qwen4.ps1                    # ROCm, 32K, thinking
#   .\run-qwen4.ps1 -Ctx 65536
#   .\run-qwen4.ps1 -Backend Vulkan    # fallback senza HIP SDK
#   .\run-qwen4.ps1 -NoThinking
#   .\run-qwen4.ps1 -Bench

param(
  [ValidateSet('Auto','Rocm','Vulkan')]
  [string]$Backend = 'Auto',
  [string]$Model = 'C:\models\qwen4\UD-IQ3_S\Qwen4-35B-A3B-UD-IQ3_S-00001-of-00002.gguf',
  [string]$Mmproj = 'C:\models\qwen4\mmproj-BF16.gguf',
  [int]$Ctx = 65536,
  [int]$Port = 8080,
  [switch]$NoThinking,
  [switch]$Bench
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Model)) { throw "Modello non trovato: $Model" }

# Auto: Vulkan fino a 32K, ROCm oltre (a 64K Vulkan crolla, ROCm tiene)
if ($Backend -eq 'Auto') {
  $rocmBin = 'C:\Program Files\AMD\ROCm\7.2\bin'
  if ($Ctx -gt 32768 -and (Test-Path $rocmBin)) { $Backend = 'Rocm' } else { $Backend = 'Vulkan' }
}

if ($Backend -eq 'Rocm') {
  $rocmBin = 'C:\Program Files\AMD\ROCm\7.2\bin'
  if (-not (Test-Path $rocmBin)) { throw "HIP SDK non trovato in ${rocmBin} - installa HIP SDK 7.2 o usa -Backend Vulkan" }
  $env:PATH = "$rocmBin;$env:PATH"
  $bin = 'D:\llama\rocm-b12977'
} else {
  $bin = 'D:\llama\b12977'
}

$server = Join-Path $bin 'llama-server.exe'
$benchExe = Join-Path $bin 'llama-bench.exe'
if (-not (Test-Path $server)) { throw "Build llama.cpp non trovata in $bin" }

# KV a q8_0: obbligatoria su Vulkan, consigliata su ROCm (libera VRAM e alza i tok/s)
$common = @(
  '-m', $Model,
  '-c', "$Ctx",
  '-lm', 'mmap',
  '-lzm', 'on',
  '-ctk', 'q8_0', '-ctv', 'q8_0',
  '-np', '1',
  '--spec-type', 'draft-mtp', '--spec-draft-n-max', '2',
  '-fa', 'on',
  '-t', '8'
)

# Visione: senza mmproj il server rifiuta le immagini (HTTP 500).
# Il projector resta su CPU per non rubare VRAM ai layer del modello.
if ($Mmproj) {
  if (Test-Path $Mmproj) {
    $common += @('--mmproj', $Mmproj, '--mmproj-device', 'none')
  } else {
    Write-Warning "mmproj non trovato ($Mmproj): input immagini disabilitato"
  }
}

if ($Bench) {
  & $benchExe -m $Model -lm mmap -lzm on `
    -ctk q8_0 -ctv q8_0 -fa on -p 2048 -n 128 -r 2 -t 8
  return
}

if ($NoThinking) {
  $common += @('--reasoning', 'off', '--temp', '0.7', '--top-p', '0.8', '--presence-penalty', '1.5', '--top-k', '20', '--min-p', '0.0')
} else {
  $common += @('--temp', '1.0', '--top-p', '0.95', '--top-k', '20', '--min-p', '0.0')
}

$common += @('--host', '127.0.0.1', '--port', "$Port")

Write-Host "Qwen4-35B-A3B ($Backend) - ctx $Ctx"
Write-Host "Web UI: http://127.0.0.1:$Port  -  API: http://127.0.0.1:$Port/v1"

& $server @common
