# Agent skills (skills CLI) — declarative installs while upstream lacks a global lock workflow

## The problem

The `skills` CLI (https://github.com/vercel-labs/skills) has no declarative, idempotent
global install command:

- No manifest: you cannot declare "this machine needs these skills" and have one command
  install exactly that.
- The global lock (`~/.agents/.skill-lock.json`, or `$XDG_STATE_HOME/skills/.skill-lock.json`
  when that variable is set) records what `add -g` installed, but nothing consumes it to
  decide what *should* be installed. Only `check` and `update -g` read it.
- Re-running `skills add` reinstalls. Nothing skips skills already in the lock.

So the lock file exists but is not the source of truth for installs. Until upstream fixes
this, chezmoi drives installs itself.

## Our workaround

Two files:

- `home/.chezmoidata/skills.yml` — declarative list: `agents` (default target agents) and
  `skillsCli` (source repo + optional skill name per entry).
- `home/.chezmoiscripts/unix/run_onchange_after_30-skills-install.sh.tmpl` — renders a
  script from that list. On each change to the YAML:

  1. Resolve the global lock path (`$XDG_STATE_HOME/skills/.skill-lock.json` if
     `XDG_STATE_HOME` is set, else `~/.agents/.skill-lock.json`).
  2. For each named skill: if it is in the lock, queue it for `skills update -g -y`;
     otherwise `skills add <source> --skill <name> -g -y -a <agents…>`.
  3. Entries without a name install every skill from the source (`--skill '*'`).

  The script never exits non-zero (missing `skills` CLI or failed installs print a warning
  only), so a keyless or offline machine still applies cleanly.

Why the lock check matters: the old guard was `[ ! -d "<source>" ]`, which tests a
relative path like `vercel-labs/skills` under the cwd. It never matched, so every YAML
change reinstalled every skill. Checking the lock makes the script idempotent: new skills
install, existing ones update.

## What is fixed upstream (as of 2026-11-30)

- [#2777](https://github.com/vercel-labs/skills/issues/2777) / PR
  [#2779](https://github.com/vercel-labs/skills/pull/2779) (merged 2026-11-27): a corrupt
  global lock is no longer silently replaced with a single-entry lock on `add -g`. The CLI
  now refuses to rewrite an unreadable lock and prints an error. Relevant to us: if our
  lock ever gets truncated, we get a loud failure instead of losing all tracked skills.
- [#2560](https://github.com/vercel-labs/skills/issues/2560) (closed, phased): lockfile
  reconciliation for the **project** lock. Landed: `skills install` with no args restores
  from `./skills-lock.json`, idempotently (skips existing dirs, `--force` overrides),
  `check` is read-only, `list` shows drift. Global restore was explicitly out of scope.

## What we are still waiting for

- [#683](https://github.com/vercel-labs/skills/issues/683) (open) — restore/relink global
  skills from `~/.agents/.skill-lock.json`. This is the one that would make our
  `run_onchange_after_30` script replaceable by `skills install -g`.
- [#165](https://github.com/vercel-labs/skills/issues/165) (open) — package-manager
  workflow with a declarative `skills.json` manifest (declared skills, integrity hashes,
  content-addressable cache). The direct successor to
  [#729](https://github.com/vercel-labs/skills/issues/729) (Skillfile, closed as
  duplicate) and close cousin of
  [#549](https://github.com/vercel-labs/skills/issues/549) (`npm ci`-style restore,
  closed — project lock only).
- Phase 4 of #2560 (TASK15/16): verifiable portable `computedHash`, lock v2, and docs on
  committing the lock while gitignoring installed skill dirs.

## When upstream lands the fix

1. If `skills install -g` starts restoring from the global lock: delete the `add_skill` /
   `in_lock` logic from the script and call `skills install -g` once. Keep `skills.yml`
   only if a declarative manifest (`skills.json`, #165) has not shipped yet — then migrate
   `skills.yml` into it and drop both workarounds.
2. Until then, do not remove the lock check: it is the only idempotency we have.

## Manual commands

```sh
skills update -g -y              # update all tracked global skills
skills check -g                  # read-only drift report
jq -r '.skills | keys[]' ~/.agents/.skill-lock.json   # what the lock tracks
```
