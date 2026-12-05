# Istruzioni globali (Pi)

## Memoria di sessione e di progetto

- All'inizio di ogni sessione leggi `HANDOFF.md` e `TODO.md` del progetto: riassumi in 5 righe dove siamo e proponi il prossimo passo. Non modificare nulla finché non è chiaro.
- A ogni milestone aggiorna `TODO.md` e `HANDOFF.md`, poi proponi un commit con un messaggio che spiega il perché.
- Prima di compattare il contesto scrivi o aggiorna `HANDOFF.md`; dopo la compaction rileggilo e verifica che nulla di essenziale sia andato perso.
- I fatti durevoli e le decisioni vanno in `MEMORY.md` con la data. Non fidarti del riassunto della compaction per i dettagli: verifica nel file o in git.
- Usa la skill `project-memory` per creare o mantenere questi file; non inventare contenuto, verifica nel repository.
- La cartella in `D:\piSessions` è un archivio/journal della sessione: la memoria viva resta nel progetto.

## Comunicazione e verifica

- **Non incollare il codice che hai già scritto su file.** Se hai creato o modificato un file, indica il percorso e riassumi cosa cambia; mostra solo i frammenti indispensabili a spiegare una scelta. Incolla il file intero solo se l'utente lo chiede esplicitamente.
- **Non raccontare il ragionamento passo-passo nella risposta.** Dai il risultato, le verifiche fatte e i prossimi passi. Il thinking, quando è attivo, resta interno: non ripeterlo nel testo.
- **Verifica prima di dichiarare finito.** Per una webapp, esegui un test end-to-end reale con Playwright (skill `playwright-e2e-verify` o il pacchetto Playwright disponibile) e riporta l'esito. Per applicazioni non web, usa il test più adatto (unit/integration) o spiega perché non è applicabile.
- Se un test non è eseguibile nell'ambiente, dillo esplicitamente invece di affermare che "funziona".
