[CmdletBinding()]
param(
  [string]$AgentDir = (Join-Path $HOME ".pi\agent"),
  [string]$SkillsDir = (Join-Path $HOME ".agents\skills"),
  [string]$SessionsDir = "",
  [switch]$SkipConfig
)

$ErrorActionPreference = "Stop"

$repo  = Split-Path -Parent $PSScriptRoot
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"

function Write-Step([string]$text) {
  Write-Host ""
  Write-Host "== $text" -ForegroundColor Cyan
}

function Backup([string]$path) {
  if (Test-Path $path) {
    $bak = "$path.bak-$stamp"
    Copy-Item $path $bak -Force
    Write-Host "   backup: $bak"
  }
}

function Merge-Json([string]$path, [scriptblock]$mutate, [string]$schema) {
  $obj = $null
  if (Test-Path $path) {
    $raw = Get-Content $path -Raw
    if ($raw -and $raw.Trim().Length -gt 0) {
      $obj = $raw | ConvertFrom-Json
    }
  }
  if ($null -eq $obj) {
    $obj = [pscustomobject]@{}
    if ($schema) { $obj | Add-Member -NotePropertyName '$schema' -NotePropertyValue $schema -Force }
  }
  & $mutate $obj
  Backup $path
  $obj | ConvertTo-Json -Depth 40 | Set-Content -Path $path -Encoding UTF8
}

if (-not (Test-Path $AgentDir)) { New-Item -ItemType Directory -Force $AgentDir | Out-Null }
if (-not (Test-Path $SkillsDir)) { New-Item -ItemType Directory -Force $SkillsDir | Out-Null }

# --- 1. AGENTS.md globale (blocco delimitato, non distrugge il resto)
Write-Step "Istruzioni globali"
$agentsPath = Join-Path $AgentDir "AGENTS.md"
$block  = (Get-Content (Join-Path $repo "AGENTS.md") -Raw).Trim()
$start  = "<!-- pi-memory-setup:start -->"
$end    = "<!-- pi-memory-setup:end -->"
$managed = "$start`n$block`n$end"

if (Test-Path $agentsPath) {
  $cur = Get-Content $agentsPath -Raw
  Backup $agentsPath
  if ($cur.Contains($start) -and $cur.Contains($end)) {
    $pre  = $cur.Substring(0, $cur.IndexOf($start))
    $post = $cur.Substring($cur.IndexOf($end) + $end.Length)
    $cur  = $pre + $managed + $post
    Write-Host "   blocco pi-memory-setup aggiornato"
  } else {
    $cur = $cur.TrimEnd() + "`n`n" + $managed + "`n"
    Write-Host "   blocco pi-memory-setup aggiunto"
  }
  Set-Content -Path $agentsPath -Value $cur -Encoding UTF8
} else {
  Set-Content -Path $agentsPath -Value ("$managed`n") -Encoding UTF8
  Write-Host "   creato: $agentsPath"
}

# --- 2. Estensione
Write-Step "Estensione session-memory"
$extDir  = Join-Path $AgentDir "extensions"
$extPath = Join-Path $extDir "session-memory.ts"
New-Item -ItemType Directory -Force $extDir | Out-Null
Backup $extPath
Copy-Item (Join-Path $repo "extensions\session-memory.ts") $extPath -Force
Write-Host "   installata: $extPath"

# --- 3. Skill
Write-Step "Skill project-memory"
$skillDir  = Join-Path $SkillsDir "project-memory"
$skillPath = Join-Path $skillDir "SKILL.md"
New-Item -ItemType Directory -Force $skillDir | Out-Null
Backup $skillPath
Copy-Item (Join-Path $repo "skills\project-memory\SKILL.md") $skillPath -Force
Write-Host "   installata: $skillPath"

# --- 4. Configurazione (merge conservativo)
if (-not $SkipConfig) {
  Write-Step "settings.json: compaction"
  $settingsPath = Join-Path $AgentDir "settings.json"
  try {
    Merge-Json -Path $settingsPath -Schema "https://pi.dev/schemas/settings.schema.json" -Mutate {
      param($o)
      if (-not $o.PSObject.Properties["compaction"]) {
        $o | Add-Member -NotePropertyName compaction -NotePropertyValue ([pscustomobject]@{
          enabled          = $true
          reserveTokens    = 16384
          keepRecentTokens = 20000
          modelOverrides   = [pscustomobject]@{
            "qwen4/qwen4-35b-a3b" = [pscustomobject]@{
              reserveTokens    = 16384
              keepRecentTokens = 24000
            }
          }
        }) -Force
        Write-Host "   compaction aggiunta"
      } else {
        Write-Host "   compaction gia' presente: lasciata invariata"
      }
      if (-not $o.PSObject.Properties["hideThinkingBlock"]) {
        $o | Add-Member -NotePropertyName hideThinkingBlock -NotePropertyValue $true -Force
        Write-Host "   hideThinkingBlock = true"
      } else {
        Write-Host "   hideThinkingBlock gia' presente: lasciato invariato"
      }
    }
  } catch {
    Write-Warning "settings.json non aggiornato: $($_.Exception.Message)"
    Write-Warning "Unisci a mano il contenuto di config\settings.compaction.json"
  }

  Write-Step "models.json: provider qwen4"
  $modelsPath = Join-Path $AgentDir "models.json"
  try {
    Merge-Json -Path $modelsPath -Schema "https://pi.dev/schemas/models.schema.json" -Mutate {
      param($o)
      if (-not $o.PSObject.Properties["providers"]) {
        $o | Add-Member -NotePropertyName providers -NotePropertyValue ([pscustomobject]@{}) -Force
      }
      if (-not $o.providers.PSObject.Properties["qwen4"]) {
        $tpl = (Get-Content (Join-Path $repo "config\models.qwen4.json") -Raw | ConvertFrom-Json)
        $o.providers | Add-Member -NotePropertyName qwen4 -NotePropertyValue $tpl.providers.qwen4 -Force
        Write-Host "   provider qwen4 aggiunto"
      } else {
        Write-Host "   provider qwen4 gia' presente: lasciato invariato"
      }
    }
  } catch {
    Write-Warning "models.json non aggiornato: $($_.Exception.Message)"
    Write-Warning "Unisci a mano il contenuto di config\models.qwen4.json"
  }
}

# --- 5. Cartella sessioni
Write-Step "Cartella sessioni"
if ($SessionsDir) {
  [Environment]::SetEnvironmentVariable("PI_SESSIONS_DIR", $SessionsDir, "User")
  Write-Host "   PI_SESSIONS_DIR (utente) = $SessionsDir"
  Write-Host "   riapri il terminale per renderla effettiva"
} else {
  Write-Host "   default: D:\piSessions se esiste D:, altrimenti ~\piSessions"
}

# --- 6. Riepilogo
Write-Step "Verifica"
Write-Host "   AGENTS.md  -> $agentsPath"
Write-Host "   estensione -> $extPath"
Write-Host "   skill      -> $skillPath"

$pi = Get-Command pi -ErrorAction SilentlyContinue
if ($pi) {
  $ver = & pi --version 2>$null
  Write-Host "   pi         -> $ver"
} else {
  Write-Warning "pi non e' nel PATH: installalo da https://pi.dev"
}

Write-Host ""
Write-Host "Fatto. Prossimi passi:" -ForegroundColor Green
Write-Host "  1. avvia (o verifica) il server del modello su http://127.0.0.1:8080/v1"
Write-Host "  2. apri Pi in un progetto e prova: /skill:project-memory"
Write-Host "  3. controlla la cartella sessione con: /memory"
