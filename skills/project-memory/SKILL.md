---
name: project-memory
description: "Crea e mantiene la memoria durevole di un progetto per sessioni lunghe con contesto limitato: AGENTS.md, MEMORY.md, TODO.md, HANDOFF.md. Usala quando si inizia un progetto o una sessione, si chiude una milestone, si sta per compattare il contesto, si termina la giornata, l'utente chiede un handoff o 'dove eravamo rimasti', oppure serve salvare fuori dalla chat decisioni, stato e prossimi passi."
---

# Memoria durevole del progetto

Il contesto del modello è memoria di lavoro: si riempie e viene compattato. La memoria che sopravvive a compaction, riavvii e cambi di modello sta nei file del progetto e in git. Questa skill crea e mantiene quei file.

## Quando usarla

- Inizio di un progetto o di una nuova sessione di lavoro.
- Fine di una milestone.
- Prima di una compaction (automatica o `/compact`).
- Fine giornata.
- L'utente dice "dove eravamo rimasti", "salva il contesto", "fai un handoff".

## Procedura

### 1. Trova la radice del progetto

Usa la radice git (`git rev-parse --show-toplevel`); se non è un repository, usa la directory di lavoro corrente.

Non creare file in `$HOME`, in una cartella di sistema o in una cartella che non contiene il progetto. Se la radice non è chiara, chiedi prima di scrivere.

### 2. Inventario (sempre prima di scrivere)

- Leggi i file esistenti prima di modificarli. Se ci sono, **aggiorna con merge**, non sovrascrivere.
- Se manca `.git`, non inizializzarlo senza chiedere.
- Se i file esistono già, riporta cosa hai cambiato invece di riscriverli da zero.

### 3. Crea i file mancanti

#### `AGENTS.md` — regole stabili (max ~80 righe)

Caricato automaticamente da Pi. Solo regole, mai cronaca.

```markdown
# AGENTS.md

## Progetto
<una frase: cosa è e per chi>

## Comandi
- build: <comando>
- test: <comando>
- run: <comando>

## Convenzioni
- <stile, struttura, naming>

## Non toccare
- <file/aree delicate e perché>

## Definizione di "fatto"
- <test verdi, lint, comportamento verificato>
```

#### `MEMORY.md` — fatti durevoli (append-only, max ~150 righe)

```markdown
# MEMORY

## Decisioni
- 2026-12-05 — <decisione> — motivo: <perché>

## Vincoli
- <limite tecnico o di prodotto che condiziona le scelte>

## Trappole
- <cosa ha già fatto perdere tempo, e come evitarlo>

## Riferimenti
- <path o link importanti>
```

#### `TODO.md` — stato e prossimi passi (max 10 voci attive)

```markdown
# TODO

## Adesso
- [ ] <prossima azione concreta>

## Dopo
- [ ] <...>

## Bloccato
- [ ] <...> — motivo: <...>
```

#### `HANDOFF.md` — checkpoint operativo (riscritto ogni volta, max ~80 righe)

```markdown
# HANDOFF — <data/ora>

## Obiettivo
<una frase>

## Stato
- Fatto: <...>
- In corso: <...>
- Bloccato: <...>

## Decisioni prese
- <...> (link a docs/adr se importante)

## File toccati
- `path` — <cosa è cambiato>

## Comandi utili
- test: <...>
- run: <...>

## Prossimi passi
1. <...>
2. <...>

## Trappole / note
- <...>

## Domande aperte
- <...>
```

### 4. Routine

- **Avvio sessione**: leggi `HANDOFF.md` e `TODO.md`, riassumi in 5 righe dove siamo e qual è il prossimo passo. Non modificare nulla finché l'utente non conferma.
- **Milestone raggiunta**: aggiorna `TODO.md`, aggiungi 3 righe a `HANDOFF.md`, proponi un commit con messaggio che spiega il perché.
- **Prima di compattare**: scrivi un `HANDOFF.md` completo, poi compaction (`/compact` con istruzioni se c'è una decisione delicata).
- **Dopo la compaction**: rileggi `HANDOFF.md` e verifica che il riassunto non abbia perso nulla di essenziale.
- **Fine giornata**: `HANDOFF.md` definitivo, `TODO.md` aggiornato, commit. Domani si riparte da lì.

### 5. Regole di igiene

- Mai segreti, token, password o dati personali nei file di memoria.
- Mai log enormi o output incollati: salva il file e cita il percorso.
- Un fatto = una riga datata in `MEMORY.md`; niente duplicati.
- `TODO.md` resta corto: se cresce, sposta il resto in un backlog.
- `HANDOFF.md` è un indice, non un diario.
- Non duplicare git: i dettagli tecnici stanno nei commit e nel diff.
- Se un file supera i limiti, potalo e dillo esplicitamente.

## Archivio sessione (D:\piSessions)

L'estensione `session-memory` crea per ogni sessione una cartella in `D:\piSessions\<progetto>\<data>_<id-sessione>` con:

- `SESSION.md` — id, progetto, cwd, apertura/chiusura
- `AGENTS.md` — copia di riferimento delle regole (quelle attive sono in `~/.pi/agent/AGENTS.md`)
- `HANDOFF.snapshot.md` — copia dell'handoff del progetto
- `PRECOMPACT.md` — note scritte prima di ogni compaction

Questa cartella è un **archivio**: non sostituisce la memoria viva del progetto. Se una sessione viene ripresa, l'estensione riusa la stessa cartella. Comando utile: `/memory` (o `/memory open`).

## Output atteso

Alla fine elenca i file creati o aggiornati e una riga di stato. Se non hai scritto nulla, spiega perché.

## Errori da evitare

- Creare i file in ogni cartella visitata invece che nella radice del progetto.
- Handoff senza path o senza prossimi passi concreti.
- Presentare un `HANDOFF.md` vecchio come se fosse attuale.
- Affidarsi al riassunto della compaction per dettagli che dovrebbero stare in `MEMORY.md`.
