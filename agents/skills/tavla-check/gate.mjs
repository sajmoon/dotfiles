#!/usr/bin/env node
// Is there something in Tavla for /tavla-check to do? Asks Tavla's REST API with the
// same filter as SKILL.md step 2, so the agent wakes only when it has work.
// Model tokens are spent only on a wake; a poll costs one or two HTTP calls.
//
//   node gate.mjs            once: exit 0 and one line per ticket if there is work, else exit 1
//   node gate.mjs --watch    poll until there is work (exit 0), or until Tavla fails 5 times in a row (exit 2)
//
// Env: TAVLA_TOKEN (the agent's bearer token), else TAVLA_TOKEN_REF (op:// reference, read with `op read`;
// default op://Personal/Tavla/agent-token). TAVLA_URL (default https://tavla.wolandapps.com).
// TAVLA_GATE_POLL seconds between polls in --watch (default 120).
// State: ~/.local/state/tavla-check/last-check (written by the skill) and gate-last-wake (written here).

import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, realpathSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const STATE = join(homedir(), ".local/state/tavla-check");
const URL_BASE = process.env.TAVLA_URL ?? "https://tavla.wolandapps.com";
const POLL_S = Number(process.env.TAVLA_GATE_POLL ?? 120);
const OVERLAP_MS = 5 * 60_000; // as the skill: query from last check minus 5 minutes
const SAME_SET_QUIET_MS = 60 * 60_000; // the same tickets wake the agent again only after an hour
const MAX_FAILS = 5;
const OPEN = ["draft", "ready", "in_progress", "needs_human"];

function token() {
  if (process.env.TAVLA_TOKEN) return process.env.TAVLA_TOKEN;
  const ref = process.env.TAVLA_TOKEN_REF ?? "op://Personal/Tavla/agent-token";
  return execFileSync("op", ["read", ref], { encoding: "utf8" }).trim();
}

function readState(name) {
  try {
    return readFileSync(join(STATE, name), "utf8").trim();
  } catch {
    return null;
  }
}

async function listAll(tok, input) {
  const items = [];
  let cursor;
  do {
    const res = await fetch(`${URL_BASE}/agent/api/list_tickets`, {
      method: "POST",
      headers: { authorization: `Bearer ${tok}`, "content-type": "application/json" },
      body: JSON.stringify({ ...input, limit: 200, ...(cursor ? { cursor } : {}) }),
      signal: AbortSignal.timeout(20_000),
    });
    if (!res.ok) throw new Error(`Tavla list_tickets: HTTP ${res.status} ${(await res.text()).slice(0, 200)}`);
    const { result } = await res.json();
    items.push(...result.items);
    cursor = result.next_cursor;
  } while (cursor);
  return items;
}

// SKILL.md step 2. Keep the two in step.
export function relevant(changed, ready) {
  const out = new Map();
  for (const t of changed) {
    // updated_by is whoever wrote last, a comment included. An agent that answered or took the
    // ticket after the human wrote has it in hand, so that ticket does not wake us.
    if (t.updated_by?.kind !== "user") continue;
    // Low priority only when a human commented on it (the skill: "unless a human's comment asks for it").
    if (t.priority === "low" && t.last_comment?.by?.kind !== "user") continue;
    out.set(t.id, { t, why: "human wrote last" });
  }
  for (const t of ready) {
    if (t.priority === "low" || out.has(t.id)) continue;
    out.set(t.id, { t, why: "ready, nobody holds it" });
  }
  return [...out.values()];
}

async function check(tok) {
  const last = readState("last-check");
  const lastMs = last ? Date.parse(last) : Date.now() - 24 * 3600_000;
  const since = new Date(lastMs - OVERLAP_MS).toISOString();
  const [changed, readyNone, readyMe] = await Promise.all([
    listAll(tok, { changed_since: since, status: OPEN }),
    listAll(tok, { status: ["ready"], delegate: "none" }),
    listAll(tok, { status: ["ready"], delegate: "me" }),
  ]);
  return relevant(changed, [...readyNone, ...readyMe]);
}

// Wake for a set of tickets once; the same set again only after an hour, so a ticket the
// skill leaves alone (over its limit, or one it cannot act on) does not wake it every poll.
function shouldWake(found) {
  const key = found.map(({ t }) => `${t.id}@${t.updated_at}`).sort().join(",");
  let prev = {};
  try {
    prev = JSON.parse(readState("gate-last-wake") ?? "{}");
  } catch {}
  if (prev.key === key && Date.now() - Date.parse(prev.at) < SAME_SET_QUIET_MS) return false;
  mkdirSync(STATE, { recursive: true });
  writeFileSync(join(STATE, "gate-last-wake"), JSON.stringify({ key, at: new Date().toISOString() }));
  return true;
}

function report(found) {
  for (const { t, why } of found) {
    console.log(`#${t.id} ${t.status} ${t.priority} [${t.project ?? "inbox"}] ${t.title} (${why})`);
  }
}

async function main() {
  const watch = process.argv.includes("--watch");
  const tok = token();
  let fails = 0;
  for (;;) {
    try {
      const found = await check(tok);
      fails = 0;
      if (found.length && shouldWake(found)) {
        report(found);
        return 0;
      }
      if (!watch) return 1;
    } catch (e) {
      fails++;
      console.error(`${new Date().toISOString()} ${e.message}`);
      if (!watch || fails >= MAX_FAILS) {
        console.log(`Tavla gate failed ${fails} time(s) in a row: ${e.message}`);
        return 2;
      }
    }
    await new Promise((r) => setTimeout(r, POLL_S * 1000));
  }
}

// Run as a script (also through the symlink in ~/.claude/skills), not when imported.
if (process.argv[1] && import.meta.url === pathToFileURL(realpathSync(process.argv[1])).href) process.exitCode = await main();
