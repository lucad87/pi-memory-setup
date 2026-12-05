import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import * as fs from "node:fs";
import * as os from "node:os";
import * as path from "node:path";
import { execFileSync } from "node:child_process";

const ROOT =
  process.env.PI_SESSIONS_DIR ||
  (process.platform === "win32" && fs.existsSync("D:\\") ? "D:\\piSessions" : path.join(os.homedir(), "piSessions"));

const AGENT_DIR = process.env.PI_CODING_AGENT_DIR || path.join(os.homedir(), ".pi", "agent");

type State = {
  dir?: string;
  root?: string;
  sessionFile?: string;
  injected?: boolean;
};

const state: State = {};

function pad(n: number): string {
  return String(n).padStart(2, "0");
}
function localDate(d = new Date()): string {
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}
function localStamp(d = new Date()): string {
  return `${localDate(d)} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
}
function slug(s: string): string {
  return s.toLowerCase().replace(/[^a-z0-9._-]+/g, "-").replace(/^-+|-+$/g, "") || "progetto";
}
function projectRoot(cwd: string): string {
  try {
    const out = execFileSync("git", ["-C", cwd, "rev-parse", "--show-toplevel"], {
      encoding: "utf8",
      timeout: 2500,
      windowsHide: true,
      stdio: ["ignore", "pipe", "ignore"],
    }).trim();
    if (out) return path.resolve(out);
  } catch {
    // non e' un repository git: usa la cwd
  }
  return path.resolve(cwd);
}
function sessionId(sessionFile: string): string {
  const base = path.basename(sessionFile, path.extname(sessionFile));
  const i = base.lastIndexOf("_");
  return i >= 0 ? base.slice(i + 1) : base;
}
function shortId(id: string): string {
  const clean = id.replace(/[^a-z0-9]/gi, "").toLowerCase();
  return clean.slice(-8) || "sessione";
}
function readIf(p: string): string | null {
  try {
    return fs.readFileSync(p, "utf8");
  } catch {
    return null;
  }
}
function writeIfMissing(p: string, content: string): void {
  if (!fs.existsSync(p)) fs.writeFileSync(p, content, "utf8");
}

const RULES = `- All'inizio della sessione leggi HANDOFF.md e TODO.md del progetto, riassumi in 5 righe dove siamo e proponi il prossimo passo.
- A ogni milestone aggiorna TODO.md e HANDOFF.md, poi proponi un commit.
- Prima di compattare il contesto scrivi o aggiorna HANDOFF.md; dopo la compaction rileggilo.
- I fatti durevoli e le decisioni vanno in MEMORY.md con la data.
- Usa la skill project-memory per creare o mantenere questi file.`;

function agentsReference(dir: string, root: string): string {
  return `# AGENTS.md — riferimento sessione

Questo file e' una copia di riferimento della sessione.
Le istruzioni attive sono in \`${path.join(AGENT_DIR, "AGENTS.md")}\` (globale) e vengono iniettate dall'estensione \`session-memory\`.

- cartella sessione: \`${dir}\`
- progetto: \`${root}\`

## Regole

${RULES}
`;
}

function sessionMd(sessionFile: string, id: string, root: string, cwd: string, reason: string): string {
  return `# SESSION - ${localDate()}

- id: ${id}
- file: ${sessionFile}
- progetto: ${root}
- cwd: ${cwd}
- aperta: ${localStamp()}
- motivo: ${reason}

## Obiettivo
<una frase: cosa vogliamo ottenere in questa sessione>

## Esito
<da compilare a fine sessione>
`;
}

function addIndexRow(project: string, id: string, dir: string, reason: string): void {
  const index = path.join(ROOT, "index.md");
  let text = readIf(index);
  if (!text) {
    text = "# Pi sessions\n\n| Data | Progetto | Sessione | Cartella | Motivo |\n|---|---|---|---|---|\n";
    fs.writeFileSync(index, text, "utf8");
  }
  if (text.includes(`| ${id} |`)) return;
  fs.appendFileSync(index, `| ${localStamp()} | ${project} | ${id} | \`${dir}\` | ${reason} |\n`, "utf8");
}

function refreshSnapshot(): void {
  try {
    if (!state.dir || !state.root) return;
    const handoff = path.join(state.root, "HANDOFF.md");
    if (fs.existsSync(handoff)) {
      fs.copyFileSync(handoff, path.join(state.dir, "HANDOFF.snapshot.md"));
    }
  } catch {
    // best effort
  }
}

function prepare(ctx: any, reason: string): void {
  const sf: string | null = ctx?.sessionManager?.getSessionFile?.() ?? null;
  if (!sf) {
    state.dir = undefined;
    return;
  }
  const cwd: string = ctx?.cwd ?? process.cwd();
  const root = projectRoot(cwd);
  const project = slug(path.basename(root));
  const projectDir = path.join(ROOT, project);
  fs.mkdirSync(projectDir, { recursive: true });

  const id = sessionId(sf);
  const sid = shortId(id);

  let dir: string | undefined;
  try {
    dir = fs
      .readdirSync(projectDir, { withFileTypes: true })
      .filter((e: fs.Dirent) => e.isDirectory() && e.name.endsWith(`_${sid}`))
      .map((e: fs.Dirent) => path.join(projectDir, e.name))
      .sort()
      .pop();
  } catch {
    dir = undefined;
  }
  if (!dir) {
    dir = path.join(projectDir, `${localDate()}_${sid}`);
    fs.mkdirSync(dir, { recursive: true });
  }

  state.dir = dir;
  state.root = root;
  state.sessionFile = sf;
  state.injected = false;

  writeIfMissing(path.join(dir, "SESSION.md"), sessionMd(sf, id, root, cwd, reason));
  writeIfMissing(path.join(dir, "AGENTS.md"), agentsReference(dir, root));

  if ((reason === "startup" || reason === "new" || reason === "fork") && !fs.existsSync(path.join(dir, "HANDOFF.snapshot.md"))) {
    const handoff = path.join(root, "HANDOFF.md");
    if (fs.existsSync(handoff)) {
      try {
        fs.copyFileSync(handoff, path.join(dir, "HANDOFF.snapshot.md"));
      } catch {
        // best effort
      }
    }
  }

  addIndexRow(project, sid, dir, reason);
}

export default function (pi: ExtensionAPI) {
  pi.on("session_start", async (event, ctx) => {
    try {
      prepare(ctx, event.reason);
      if (state.dir) {
        try {
          ctx.ui.notify(`Memoria sessione: ${state.dir}`, "info");
        } catch {
          // modalita' non interattiva
        }
      }
    } catch {
      // non bloccare mai l'avvio di Pi
    }
  });

  pi.on("before_agent_start", async (event: any, _ctx) => {
    try {
      if (!state.dir) return;
      const line = `Memoria di sessione: ${state.dir} (archivio). La memoria viva e' nel progetto: leggi HANDOFF.md e TODO.md, aggiornali a ogni milestone, usa la skill project-memory.`;

      const opts = event?.systemPromptOptions;
      if (opts && Array.isArray(opts.promptGuidelines)) {
        opts.promptGuidelines.push(line);
      }

      if (!state.injected) {
        state.injected = true;
        return {
          message: {
            customType: "session-memory",
            display: false,
            content: `## Memoria di sessione\n\nCartella archivio: ${state.dir}\nProgetto: ${state.root}\n\n${RULES}\n\nNon inventare contenuto: verifica nel repository. La cartella di sessione non sostituisce la memoria del progetto.`,
          },
        };
      }
    } catch {
      // ignora
    }
  });

  pi.on("session_before_compact", async (event: any, _ctx) => {
    try {
      if (!state.dir) return;
      const tokens = event?.preparation?.tokensBefore ?? "?";
      fs.appendFileSync(
        path.join(state.dir, "PRECOMPACT.md"),
        `\n## ${localStamp()}\nmotivo: ${event?.reason ?? "?"}\ntoken prima: ${tokens}\n`,
        "utf8",
      );
      refreshSnapshot();
    } catch {
      // ignora
    }
  });

  pi.on("session_shutdown", async (event, _ctx) => {
    try {
      if (!state.dir || event.reason === "reload") return;
      fs.appendFileSync(path.join(state.dir, "SESSION.md"), `\n- chiusa: ${localStamp()} (${event.reason})\n`, "utf8");
      refreshSnapshot();
    } catch {
      // ignora
    }
  });

  pi.registerCommand("memory", {
    description: "Mostra la cartella di memoria della sessione ('open' per aprirla)",
    handler: async (args, ctx) => {
      if (!state.dir) {
        try {
          ctx.ui.notify("Nessuna cartella di memoria per questa sessione", "warn");
        } catch {
          // ignora
        }
        return;
      }
      if ((args ?? "").trim() === "open") {
        try {
          execFileSync("explorer.exe", [state.dir], { windowsHide: true });
        } catch {
          // ignora
        }
      }
      try {
        ctx.ui.notify(`Memoria: ${state.dir}`, "info");
      } catch {
        // ignora
      }
    },
  });
}
