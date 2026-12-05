# RUNBOOK — installazione per un agente AI

Istruzioni per un agente che deve configurare Pi su un PC nuovo partendo da questo repository. Segui i passi in ordine, verifica ogni esito, non improvvisare.

## Guardrail

- Non avviare server di modelli se ce n'è già uno in ascolto: controlla prima con `Invoke-RestMethod http://127.0.0.1:8080/v1/models`.
- Non sovrascrivere file dell'utente senza backup: l'installer lo fa da solo, non aggirarlo.
- Non inserire segreti nei file. Il provider locale usa `apiKey: "local"`.
- Se un JSON non è valido, fermati e unisci a mano i frammenti in `config/`.

## 1. Precondizioni

```powershell
pi --version        # deve essere >= 1.7.0
node --version      # deve essere >= 22.19
git --version
```

Se `pi` manca, installalo da <https://pi.dev> e fermati finché non funziona.

## 2. Clona

```powershell
cd $HOME
git clone https://github.com/lucad87/pi-memory-setup.git
cd pi-memory-setup
```

## 3. Ispeziona prima di installare

```powershell
Test-Path "$HOME\.pi\agent\AGENTS.md"
Test-Path "$HOME\.pi\agent\settings.json"
Test-Path "$HOME\.pi\agent\models.json"
Test-Path "$HOME\.agents\skills"
```

Se `AGENTS.md` esiste, l'installer aggiunge un blocco delimitato: va bene, ma verifica dopo che il contenuto preesistente sia intatto.

## 4. Installa

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

Varianti:

```powershell
# percorsi non standard
.\scripts\install.ps1 -AgentDir "D:\pi-agent" -SkillsDir "D:\skills" -SessionsDir "D:\piSessions"

# solo copia file, nessuna modifica ai JSON
.\scripts\install.ps1 -SkipConfig
```

## 5. Verifica

```powershell
Get-ChildItem "$HOME\.pi\agent\extensions"
Get-Content "$HOME\.pi\agent\AGENTS.md" -TotalCount 20
Test-Path "$HOME\.agents\skills\project-memory\SKILL.md"
Get-Content "$HOME\.pi\agent\settings.json" -Raw | ConvertFrom-Json | Out-Null; "settings JSON ok"
Get-Content "$HOME\.pi\agent\models.json" -Raw  | ConvertFrom-Json | Out-Null; "models JSON ok"
```

Controlla che `settings.json` contenga `compaction.enabled = true` e `hideThinkingBlock = true`, e che `models.json` contenga `providers.qwen4`.

## 6. Smoke test

Serve un server OpenAI-compatibile già attivo. Verifica senza avviarne uno:

```powershell
try { (Invoke-RestMethod http://127.0.0.1:8080/v1/models -TimeoutSec 3).data.id } catch { "nessun server su 8080" }
```

Se c'è:

```powershell
$t = Join-Path $env:TEMP "pi-memory-smoke"
New-Item -ItemType Directory -Force $t | Out-Null
Set-Content (Join-Path $t "README.md") "# smoke" -Encoding utf8
cd $t
pi -p "In una riga: qual e la cartella di memoria di sessione che hai in contesto?"
```

Atteso: la risposta cita un percorso sotto `D:\piSessions` (o `PI_SESSIONS_DIR`/`~/piSessions`) e la cartella esiste su disco con `SESSION.md` e `AGENTS.md`.

Poi verifica il resume:

```powershell
pi -c -p "Ripeti solo il percorso della cartella di memoria."
```

Atteso: stesso percorso, nessuna nuova cartella.

Se non c'è un server, salta lo smoke test e segnala che il provider va configurato (passo 7).

## 7. Provider

Il default punta a `http://127.0.0.1:8080/v1` con modello `qwen4-35b-a3b`. Per un altro runtime modifica `providers.qwen4.settings.baseUrl`/`baseUrl` e l'`id` del modello in `models.json`, oppure chiedi all'utente quale endpoint usare.

Per un modello diverso, aggiorna anche i limiti (`contextWindow`, `maxTokens`) e, se serve, `compaction.modelOverrides`.

## 8. Report finale

Riporta:

- file installati (percorsi)
- backup creati
- esito JSON
- esito smoke test (cartella creata, resume riuscito)
- cosa resta da fare (es. server da avviare, modello da scaricare)

## Troubleshooting

| Sintomo | Causa probabile | Azione |
|---|---|---|
| `pi` non trova l'estensione | percorso errato | deve essere `~/.pi/agent/extensions/session-memory.ts` |
| La skill non appare | cartella sbagliata | deve essere `~/.agents/skills/project-memory/SKILL.md` |
| Nessuna cartella in `D:\piSessions` | estensione non caricata o sessione ephemeral (`--no-session`) | riavvia Pi (o `/reload`), non usare `--no-session` |
| Errore JSON | file con commenti (JSONC) | unisci a mano i frammenti in `config/` |
| Provider non risponde | server spento o porta diversa | controlla `baseUrl`; non avviare server senza chiedere |
