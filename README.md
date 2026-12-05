# Pi memory setup

Setup portabile per [Pi](https://pi.dev) che dà all'agente una **memoria durevole di progetto** e un **archivio per sessione**, così le sessioni lunghe sopravvivono alla compaction del contesto anche con un modello locale a 32K/64K.

## Cosa installa

| Percorso | Contenuto |
|---|---|
| `~/.pi/agent/AGENTS.md` | istruzioni globali, sempre nel system prompt |
| `~/.pi/agent/extensions/session-memory.ts` | estensione: archivia ogni sessione, inietta le regole, snapshot pre-compaction |
| `~/.agents/skills/project-memory/SKILL.md` | skill con procedura e template dei file di memoria |
| `~/.pi/agent/settings.json` | aggiunge `compaction` e `hideThinkingBlock` (se assenti) |
| `~/.pi/agent/models.json` | aggiunge il provider `qwen4` (se assente) |

## Requisiti

- **Pi 1.7+** (`pi --version`)
- **Node.js 22.19+** (richiesto da Pi)
- Windows con PowerShell 5.1+
- (opzionale) un server locale OpenAI-compatibile per il provider `qwen4`

## Installazione rapida

```powershell
git clone https://github.com/lucad87/pi-memory-setup.git
cd pi-memory-setup
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

L'installer:

- fa un **backup** di ogni file che tocca (`*.bak-<timestamp>`);
- non sovrascrive un `AGENTS.md` esistente: aggiunge un blocco delimitato da `<!-- pi-memory-setup:start/end -->` e lo aggiorna ai run successivi;
- non tocca `compaction` o `providers.qwen4` se esistono già;
- se un JSON non è valido, si ferma su quel file e ti dice di unire a mano i frammenti in `config/`.

Opzioni:

```powershell
.\scripts\install.ps1 -AgentDir "D:\pi-agent" -SkillsDir "D:\skills" -SessionsDir "D:\piSessions"
.\scripts\install.ps1 -SkipConfig      # solo file, nessuna modifica ai JSON
```

## Come funziona

Tre livelli:

1. **Finestra di contesto** (64K o quello che usi) = memoria di lavoro.
2. **Sessione Pi** = storia su disco, con compaction automatica (riassunto + ultimi messaggi).
3. **File di progetto** = memoria durevole: `AGENTS.md`, `MEMORY.md`, `TODO.md`, `HANDOFF.md`, più git.

L'estensione crea per ogni sessione:

```
D:\piSessions\<progetto>\<data>_<id-sessione>\
  SESSION.md             # id, progetto, apertura/chiusura
  AGENTS.md              # copia di riferimento delle regole
  HANDOFF.snapshot.md    # copia dell'handoff del progetto
  PRECOMPACT.md          # note prima di ogni compaction
D:\piSessions\index.md   # registro di tutte le sessioni
```

Con `resume` riusa la cartella della sessione esistente; con `new`/`fork` ne crea una nuova.

Comandi: `/memory` (mostra la cartella), `/memory open` (la apre in Explorer).

## Uso quotidiano

Nel progetto in cui lavori, la prima volta:

```
/skill:project-memory crea la memoria durevole di questo progetto
```

Poi l'abitudine è nelle istruzioni globali: all'avvio legge `HANDOFF.md` e `TODO.md`, a ogni milestone li aggiorna, prima di compattare scrive l'handoff.

## Modello locale (opzionale)

Il provider `qwen4` punta a `http://127.0.0.1:8080/v1`. Se usi un altro runtime (llama.cpp, LM Studio, vLLM) cambia `baseUrl` in `models.json`. Vedi `optional/qwen4/` per l'esempio usato su una RX 9070 XT con Qwen4-35B-A3B.

## Disinstallazione

Rimuovi i file installati e ripristina i backup:

```powershell
Remove-Item ~/.pi/agent/extensions/session-memory.ts
Remove-Item ~/.agents/skills/project-memory -Recurse
# ripristina AGENTS.md / settings.json / models.json dal .bak più recente
```

I file in `D:\piSessions` sono tuoi: cancellali solo se non ti servono.

## Struttura del repository

```
AGENTS.md                     istruzioni globali da installare
extensions/session-memory.ts  estensione Pi
skills/project-memory/        skill
config/                       frammenti JSON di riferimento
scripts/install.ps1           installer
docs/ARCHITECTURE.md          come funziona
optional/qwen4/               esempio di server locale (hardware-specifico)
RUNBOOK.md                    istruzioni per un agente AI
```

## Licenza

MIT
