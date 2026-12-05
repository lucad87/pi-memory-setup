# Architettura

## Il problema

Un modello locale con 32K o 64K di contesto non può contenere una giornata di lavoro. La compaction di Pi riassume la storia e continua, ma un riassunto fatto dallo stesso modello a 3-4 bit è lossy: dettagli, path e decisioni possono sparire.

La soluzione non è "più contesto", ma **spostare la memoria fuori dalla finestra**.

## I tre livelli

| Livello | Dove | Chi lo gestisce | Vita |
|---|---|---|---|
| Lavoro | contesto del modello | Pi + compaction | minuti |
| Storia | `~/.pi/agent/sessions/**/*.jsonl` | Pi, automatico | giorni |
| Verità | `AGENTS.md`, `MEMORY.md`, `TODO.md`, `HANDOFF.md` + git | agente e umano | mesi |

## I tre pezzi di questo repository

1. **`AGENTS.md` globale** (`~/.pi/agent/AGENTS.md`)
   È l'unico meccanismo "sempre caricato": Pi lo mette nel system prompt in ogni sessione e in ogni progetto. Contiene il protocollo (leggi HANDOFF/TODO all'avvio, aggiorna a milestone, prima/dopo compaction) e il rimando alla skill.

2. **Estensione** (`~/.pi/agent/extensions/session-memory.ts`)
   Fa le cose che il modello non può fare in modo affidabile:
   - sa se la sessione è nuova, ripresa o forkata (`session_start.reason`);
   - conosce l'ID sessione stabile (`ctx.sessionManager.getSessionFile()`);
   - crea o riusa `D:\piSessions\<progetto>\<data>_<id8>`;
   - scrive `SESSION.md`, `AGENTS.md` di riferimento, `HANDOFF.snapshot.md`;
   - registra tutto in `index.md`;
   - inietta nel contesto percorso e regole (`before_agent_start`);
   - prima di una compaction scrive `PRECOMPACT.md` e aggiorna lo snapshot;
   - alla chiusura annota ora e motivo.

3. **Skill** (`~/.agents/skills/project-memory/SKILL.md`)
   La procedura dettagliata: come creare i file nel progetto, i template, le regole di igiene. Viene caricata solo quando serve — e l'`AGENTS.md` globale + l'estensione fanno sì che serva nei momenti giusti.

## Perché la memoria viva sta nel progetto

- Pi carica automaticamente `AGENTS.md` dalla directory di lavoro: se stesse altrove non verrebbe letto.
- I file devono viaggiare con il repository (git, branch, code review).
- `D:\piSessions` è un journal: utile per riprendere e per audit, ma non è la fonte di verità.

## Flusso di una sessione

```
avvio
  └─ estensione: trova/crea cartella, scrive SESSION.md, inietta le regole
     └─ agente: legge HANDOFF.md + TODO.md, riassume, propone il passo
        └─ lavoro a milestone
           ├─ aggiorna TODO.md / HANDOFF.md
           └─ commit
        └─ ~49K token (64K − 16K reserve)
           └─ compaction: riassunto + ultimi 24K
              └─ estensione: PRECOMPACT.md + snapshot handoff
                 └─ agente: rilegge HANDOFF.md e continua
chiusura
  └─ estensione: annota chiusura in SESSION.md
```
