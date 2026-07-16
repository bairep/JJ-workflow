# jj workflow — aliases + playbook

**All jj commands are 2–3 keystrokes; every mistake is one `ju` away.**

Why it matters: jj has no staging area, no stashes, and no "current branch" — the daily loop collapses to ~6 aliases. Source of truth for the alias code is `~/.zshrc` (mirrored below).

---

## The mental model

4 facts replace most of Git:

- **The working copy IS a commit** called `@`. No staging, no stash — saving a file already "committed" it. `@-` is its parent.
- **Bookmarks are branch names that never move on their own.** You point them somewhere explicitly (`jbm`, `jmm`). `main` only advances when you say so.
- **You're never "on a branch."** Finished work is sealed by starting the next change (`jn`). Anonymous changes are fine — nothing gets garbage-collected.
- **Every command is an operation** recorded in the op log. `ju` undoes the last one — including a bad rebase, abandon, or even a bad undo.

---

## Alias reference

### Setup

| Alias | Runs | Use |
|---|---|---|
| `ji` | `jj git init --colocate` | new/existing repo, keeps `.git` |
| `jr <url>` | `jj git remote add origin <url>` | wire up GitHub |

### Daily loop

| Alias | Runs | Use |
|---|---|---|
| `jn msg…` | `jj new` + `describe` | seal current work, start next change |
| `jnm msg…` | `jj new main` + `describe` | start a change **on top of main** |
| `js` | `jj st` | status |
| `jd` | `jj diff` | what changed in `@` |
| `jm msg…` | `jj describe -m` | reword `@`'s description |
| `jsh [rev]` | `jj show` | description + diff of any change |
| `jl` / `jll` | `jj log` / `--stat` | history / with file stats |

### Edit history

| Alias | Runs | Use |
|---|---|---|
| `je <rev>` | `jj edit` | jump into an old change; edits amend it live |
| `jsq` | `jj squash` | fold `@` into its parent |
| `jsp` | `jj split` | split `@` in two (interactive) |
| `ja [rev]` | `jj abandon` | drop a change; children rebase onto its parent |

### Bookmarks (jj's branches)

| Alias | Runs | Use |
|---|---|---|
| `jb <name>` | `bookmark create` | name the current change (already exists? use `jbm` to move it) |
| `jbl` | `bookmark list` | list bookmarks |
| `jbd <name>` | `bookmark delete` | delete a bookmark |
| `jbm <name> [rev]` | `bookmark move --to` | move bookmark (default target `@-`) |
| `jbc [name]` | `diff --from main --to` | what a bookmark adds vs main (default `@`) |
| `jmm` | `bookmark move main --to @-` | **advance main** to the change you just sealed |

### Rebase & merge

| Alias | Runs | Use |
|---|---|---|
| `jrb [dest]` | `jj rebase -d` (default `main`) | sync your branch with latest main |
| `jmg r1 r2` | `jj new r1 r2` | true merge change with 2+ parents |
| `jcl` | `log -r "conflicts()"` | find unresolved conflicts |

**`jrb` moves your branch onto main — it does not move main.** Rebasing and merging are different steps: `jrb`/`jj rebase` only relocates commits; `jmm`/`jbm main <rev>` is what actually advances the `main` bookmark (jj's "merge into main"). None of these need you to be "on" a branch — `jbm main experiment-x`, `jj rebase -b experiment-x -d main`, and `jsh feature-x@origin` all take the target as an argument and work from wherever `@` currently sits. The one exception is bare `jrb`/`jj rebase -d main`, which implicitly targets `@` — pass `-b <bookmark>` to rebase something you're not sitting on.

### Undo — the safety net

| Alias | Runs | Use |
|---|---|---|
| `ju` | `jj undo` | undo the last operation, whatever it was |
| `jol` | `jj op log` | timeline of every operation |
| `jor <op-id>` | `jj op restore` | reset whole repo to that point in time |

### Sync

| Alias | Runs | Use |
|---|---|---|
| `jp` | `git push --allow-empty-description --bookmark main` | ship main |
| `jpb <name>` | `git push --allow-empty-description --bookmark <name>` | push a feature bookmark (PRs) |
| `jf` | `git fetch && git import` | pull remote state |

---

## The walkthrough

All flows below were verified live in a practice repo (jj 0.41.0, 2026-07-10) — quoted outputs are real.

### 0. New repo → GitHub — create it empty

**One rule prevents every first-push problem: GitHub must never make the first commit.**

```
ji                                   # jj git init --colocate
# …edit files…
jm "initial commit"                  # describe the work in @
jn "next thing"                      # seal it
jj bookmark create main -r @-        # name the sealed change main
gh repo create <name> --private      # EMPTY repo — no README, .gitignore, or license
jr git@github.com:<user>/<name>.git  # wire up origin
jp                                   # first push auto-creates + tracks main@origin
```

- **Create the GitHub repo empty.** Every "Initialize this repository with…" checkbox (README, .gitignore, license) makes a commit on GitHub that shares no ancestor with your local history. Web UI: leave all three unchecked; `gh repo create` without `--add-readme` is already safe.
- **Always colocate (`ji`), even in a brand-new project.** Keeping `.git` means the `gh` CLI, IDEs, and CI keep working; jj syncs with git automatically.
- **No track step needed.** `jp` (`git push --bookmark main`) auto-tracks a remote bookmark it creates. Tracking is only manual when the remote bookmark already existed before your first push.

**Already diverged?** GitHub made an initial commit before your first push (hit + fixed live, 2026-07-10):

```
jr git@github.com:<user>/<name>.git   # wire up origin (skip if already added)
jf                                    # remote shows up as main@origin (untracked)
jj rebase -s <first-local-commit> -d main@origin    # graft local history on top
jj bookmark track main@origin         # jj refuses to push to untracked bookmarks
jp
```

The push refusal is jj's safety check against clobbering a branch it has never seen — not a broken setup. Rebase works here because the two histories touch different files; conflicts would be stored in the commits, fixable at leisure (§4).

### 1. The daily rhythm — memorize this one line

```
jnm "msg"  →  edit files  →  jn "next thing"  →  jmm  →  jp
```

| Step | What actually happens |
|---|---|
| `jnm add login form` | New change stacked on `main`, described. `main` untouched. |
| edit files, `js` / `jd` | Work lives in `@` automatically. `jm "better msg"` rewords anytime. |
| `jn start next task` | Seals the login change — it's now `@-`, you're in a fresh change. |
| `jmm` | Moves `main` bookmark to `@-` (the sealed work). This *is* the merge for trunk flow. |
| `jp` | Pushes `main` to origin. |

Verified: after `jmm`, jj reported `Moved 1 bookmarks to wzkznxpu main | add login form` — main advanced, the in-progress change stayed on top of it. Start each session with `jf` to sync.

**Gotcha:** there's no "go back to main" step. `jmm` moves main to `@-`, which is only your latest work if you've sealed it with `jn` first. Mid-edit and want it in main *right now*, before starting the next task? Skip the reseal: `jbm main @` moves main straight to your current, unsealed change.

### 2. Feature you might not merge

```
jnm try dark mode     # change on main; main is untouched
jb experiment-x       # name it so you can find/push it
jpb experiment-x      # optional: push for a PR
```

- Kill it: `ja` — or just walk away; anonymous heads are kept forever, no garbage collection.
- Keep it: rebase + advance main (below).

### 3. Review a PR — from main, without moving

```
jf                          # fetch + import; the PR's push shows up as feature-x@origin
jbl --all                   # see it (untracked remote bookmarks only show with --all)
jsh feature-x@origin        # description + full diff — @ never moves
jd -r feature-x@origin      # just the diff, if that's all you need
```

- Any `-r <rev>` command works against a remote bookmark directly — you can read the whole PR while sitting on main.
- Want to run the code? `jj new feature-x@origin` makes a disposable scratch change on top to poke around in; it doesn't amend the PR's commit. `jn`/`jnm` moves you on afterward.
- Comments/approval happen on GitHub — jj has no review system of its own.
- Merge once approved, still without leaving main:
  - Let GitHub's Merge/Squash button do it, then `jf` — since `main` is tracked, the merge lands in your local `main` bookmark automatically.
  - Or merge locally: `jj bookmark track feature-x@origin` gives you a local handle on it; rebase if main has moved since the PR opened (`jj rebase -b feature-x -d main`), then `jbm main feature-x` and `jp`. Skip the rebase if the PR's already based on current main.
- Afterwards: `jf` again, then drop the merged bookmark with `jbd feature-x`.

### 4. Main moved? Rebase

```
jf                    # fetch latest main
jrb                   # rebase your current branch onto main (jrb <dest> for anything else)
jcl                   # any conflicts? (they don't block you)
```

Big difference from Git: **conflicts don't block you.** They're stored inside commits — fix them whenever; `jj resolve` for a tool; `ju` backs out a bad rebase entirely.

Gotcha (hit in the demo): `jrb` rebases the branch you're *sitting on*. To rebase a branch you're not on: `jj rebase -b <bookmark> -d main`.

### 5. Merge two diverged branches into main

Two ways, depending on whether the fork should stay visible in history.

**True merge (keep both histories)** — parents = current `main` + both branches, so the merge commit is a real descendant of main's tip:

| Step | Command | What it does |
|---|---|---|
| 1 | `jf` | sync first — make sure local `main` matches the remote before you move it |
| 2 | `jmg main branchA branchB -m "merge branchA, branchB into main"` | creates the merge commit (`@`) with **3 parents**: current `main`, `branchA`, `branchB` |
| 3 | `jcl` | check for unresolved conflicts |
| 4 | *(if conflicts)* edit the files directly — they live in `@`, the working copy — or `jj resolve` for a tool | resolves them; `@` amends automatically |
| 5 | `jbm main @` | point `main` at the merge commit itself |
| 6 | `jp` | push |

A merge in jj is just a new change with 2+ parents. `jmg` is `jj new` — the merge commit *is* `@`, so unlike the daily loop, step 5 uses `jbm main @` instead of `jmm` (which targets `@-`, the parent — wrong commit here).

**Watch out for:**

- **Always include `main` as a parent** (`jmg main branchA branchB`, not just `jmg branchA branchB`). Without it, the merge commit isn't a descendant of main's current tip — moving main onto it rewrites main backward instead of advancing it.
- **`jj git push` refuses commits with unresolved conflicts.** `jp` will error with `Won't push commit ... since it has conflicts` until `jcl` comes back empty. Conflicts don't block anything locally — only the push.
- **Push is a safety-checked, not a force-push.** `jp` behaves like `git push --force-with-lease`: if remote `main` moved since your last `jf`, the push is rejected. Re-run `jf`, and redo `jbm main @` if main moved out from under your merge commit.

**Rebase instead (linear history, no merge commit)** — fast-forward each branch onto main in turn:

```
jj rebase -b branchA -d main
jbm main branchA
jj rebase -b branchB -d main
jbm main branchB
jp
```

Prefer rebase for solo work or when the fork doesn't need to stay visible; use the true merge when both lines of history matter.

### 6. Undo — the reason to relax

```
ju                    # undo the last operation, whatever it was
jol                   # op log: every operation ever run, with exact args
jor <op-id>           # time-travel the whole repo back to that operation
```

- `ju` undoes **any** operation: a rebase, an abandon, a bookmark move, even a merge. Verified: merged `experiment-x`, ran `ju` → `Undid operation: … new empty commit`, repo exactly as before.
- `jol` shows the args of every op (e.g. `args: jj rebase -b experiment-x -d main`) — grab an id for `jor`.
- `ju` twice = redo. File-level discard: `jj restore <file>`.

**The bottom line:** you can't lose work in jj — every operation is journaled, so experiment freely.
