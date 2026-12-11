// Reads herdr-run-skill's own files (not herdr-runs, which reaches other machines over ssh and can pass the 10 s limit).
import { existsSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import { run, v } from "./trick.ts";

const STATE = join(process.env.HOME ?? "", ".local/state/herdr-run-skill");
const FINISHED = new Set(["done", "idle", "quiet", "parallel", "kept", "rebooked"]);
const DAY = 86_400_000;

type Job = { name: string; stamp: string; status: string; detail: string; tokens: number };

function readJobs(now: number): Job[] {
  const path = join(STATE, "history.log");
  if (!existsSync(path)) return [];
  const since = new Date(now - 14 * DAY).toISOString();
  const jobs = new Map<string, Job>();
  for (const line of readFileSync(path, "utf8").split("\n")) {
    const [stamp, name, status, ...rest] = line.split(" ");
    if (!stamp || !name || !status || stamp < since || name.endsWith("-pull")) continue;
    const detail = rest.join(" ");
    const tokens = Number(detail.match(/tokens=(\d+)/)?.[1] ?? 0);
    const job = jobs.get(name) ?? { name, stamp, status, detail, tokens: 0 };
    // parallel, kept and rebooked note what a run did on the way; the run's outcome is the line after them.
    if (!["parallel", "kept", "rebooked"].includes(status)) Object.assign(job, { stamp, status, detail });
    job.tokens += tokens;
    jobs.set(name, job);
  }
  return [...jobs.values()];
}

function readAudit(now: number): { stale: string[]; stopped: boolean } {
  const path = join(STATE, "audit.stale");
  if (!existsSync(path)) return { stale: [], stopped: true };
  const stale = readFileSync(path, "utf8").split("\n").filter((line) => line.trim() !== "");
  return { stale, stopped: now - statSync(path).mtimeMs > 2 * 3_600_000 };
}

const millions = (tokens: number): string => (tokens === 0 ? "-" : `${(tokens / 1e6).toFixed(1)}M`);

run((t) => {
  const now = Date.now();
  const jobs = readJobs(now);
  const audit = readAudit(now);
  const failed = jobs.filter((job) => !FINISHED.has(job.status));
  // Older failures stay on the page; only the last two days count toward the chip.
  const recent = new Date(now - 2 * DAY).toISOString();
  const problems = failed.filter((job) => job.stamp >= recent).length + audit.stale.length + (audit.stopped ? 1 : 0);
  const tokens = jobs.reduce((sum, job) => sum + job.tokens, 0);

  t.status({ text: problems === 0 ? "runs ok" : `${problems} to look`, icon: "clock", tone: problems === 0 ? "muted" : "warn" });
  t.dashboard({ label: "runs", icon: "clock", badge: problems });

  const sorted = [...failed, ...jobs.filter((job) => FINISHED.has(job.status)).sort((a, b) => b.stamp.localeCompare(a.stamp))];
  const notes = audit.stopped
    ? [v.card([v.para("The hourly audit has not run for over 2 hours: herdr-run-skill-audit.launchd.log says why.")], { tone: "danger" })]
    : audit.stale.length > 0
      ? [v.card([v.para(`Late: ${audit.stale.join(". ").slice(0, 1500)}`)], { tone: "warn" })]
      : [];
  t.session({
    subtitle: `${jobs.length} jobs in 14 days, ${millions(tokens)} tokens`,
    view: [
      ...notes,
      v.list(sorted.slice(0, 40).map((job) =>
        v.row(job.name, {
          end: `${job.status} · ${millions(job.tokens)}`.slice(0, 24),
          tone: FINISHED.has(job.status) ? "plain" : "warn",
        }, [v.para(`last ${job.stamp.slice(5, 16).replace("T", " ")} UTC`)]))),
    ],
  });
});
