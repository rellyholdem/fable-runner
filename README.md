# 🜂 fable-runner

> A Claude Code skill for running **Fable 5** — the heavy model — as a background
> subagent, **and actually trusting the result.**

Fable 5 is the strongest model in the lineup for hard, multi-step work: deep
analysis, long audits, gnarly multi-hop reasoning. But the moment you hand a task
to a *background* Fable subagent, three things bite you — and the harness warns
you about none of them:

- **It silently turns into Opus.** A blunt keyword classifier scans everything the
  subagent sees and, on a single trigger word, latches the run onto a fallback
  model. You asked for Fable; you quietly got Opus — for the whole run.
- **It looks hung when it isn't.** Fable is *slow* — 5 to 15 minutes on a real
  task — and often writes nothing until the end. Kill it early and you throw away
  good work (and spawn confusing duplicates).
- **It flips mid-run.** "Fable at turn 1" does not mean "Fable at turn 30." The
  latch can trip halfway through.

`fable-runner` is the distilled, **empirically-proven** playbook for beating all
three — plus a tiny verifier that reads a subagent's transcript and tells you
which model *actually* did the work.

## Why this exists

Most "use a stronger model" advice stops at *"set `model: fable`."* In practice
that is where the trouble **starts**. This skill is the part nobody writes down:
how to keep Fable *being* Fable, how to tell when it didn't, and how to structure
work so a slow, occasionally-flaky heavy model still finishes the job. Every rule
here was learned by running Fable in anger and measuring what came back — not from
documentation.

## The 60-second version

1. **Neutralize the words.** The filter is keyword-based, not semantic — and it
   reads *everything* the subagent sees (your prompt, the brief, files it opens,
   even the working path and injected context). Strip trigger lexicon; use plain
   engineering language.
2. **Brief in a file, sterile launch prompt.** Keep the spawn prompt short and
   clean; put the substance in a `BRIEF.md` inside a dedicated folder.
3. **Verify the model — at the start *and* the end.** `fable-check.sh <transcript>`
   → `OK_FABLE` / `WRONG_MODEL`. Re-check at the end; the latch flips.
4. **Give it time.** Slow ≠ hung. Judge liveness by transcript growth, not silence.
5. **Decompose big jobs.** Fable nails many small turns and stalls on one giant
   turn. Split work into bounded shards that write incrementally.
6. **Don't over-parallelize.** Concurrency raises the silent-fallback rate.
7. **Verify its output yourself.** Brilliant — but confident even when wrong.
   Every finding is a lead until you check it against ground truth.

Full playbook: **[`skills/fable-runner/SKILL.md`](skills/fable-runner/SKILL.md)**.

## What's inside

```
fable-runner/
├── .claude-plugin/
│   ├── plugin.json          # makes this repo a Claude Code plugin
│   └── marketplace.json     # makes this repo a one-plugin marketplace
└── skills/fable-runner/
    ├── SKILL.md             # the playbook (the full recipe)
    ├── scripts/
    │   └── fable-check.sh   # verify a subagent's REAL model from its transcript
    └── references/
        ├── mechanism.md     # why fable→Opus happens; config knobs; the A/B proof
        └── templates.md     # copy-paste brief / launch prompt / decomposition
```

## Install

### Method A — manual (always works, zero plugin machinery)
```bash
cp -r skills/fable-runner ~/.claude/skills/
```
The skill is now available; it auto-triggers whenever you spawn a `model: fable`
subagent, or invoke it with `/fable-runner`.

### Method B — as a marketplace plugin
```text
/plugin marketplace add <path-or-git-url-of-this-repo>
/plugin install fable-runner@rellyholdem-skills
```
A local path works with no hosting at all; a git URL works for any clone.

## The verifier

```bash
skills/fable-runner/scripts/fable-check.sh <agent-output.jsonl> [journal.md]
# → model counts + VERDICT=OK_FABLE | WRONG_MODEL | NO_MODEL_YET
```

It greps **only** the `model` field out of the subagent transcript (never dumps
the whole thing into your context) and applies the right test: failure is the
*absence* of Fable, not the presence of a few Opus aux records.

## How it was made

Distilled from real, heavy use of Fable as a subagent. The keyword-fallback was
pinned down with a controlled **A/B**: two identical, benign tasks (write five
haiku about nature) — the clean prompt stayed Fable; the same task under a persona
that merely *named* sensitive topics flipped to Opus. The fallback mechanism was
then confirmed against the Claude Code CLI bundle. The slowness, the mid-run
latch, and the decomposition pattern were all learned the hard way, by watching
real runs and measuring which model answered.

## License

[MIT](LICENSE) — use freely.
