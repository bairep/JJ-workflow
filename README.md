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
| `jb <name>` | `bookmark create` (or `set`) | name the current change |
| `jbl` | `bookmark list` | list bookmarks |
| `jbd <name>` | `bookmark delete` | delete a bookmark |
| `jbm <name> [rev]` | `bookmark move --to` | move bookmark (default target `@-`) |
| `jmm` | `bookmark move main --to @-` | **advance main** to the change you just sealed |

### Rebase & merge

| Alias | Runs | Use |
|---|---|---|
| `jrb [dest]` | `jj rebase -d` (default `main`) | move your branch onto latest main |
| `jmg r1 r2` | `jj new r1 r2` | true merge change with 2+ parents |
| `jcl` | `log -r "conflicts()"` | find unresolved conflicts |

### Undo — the safety net

| Alias | Runs | Use |
|---|---|---|
| `ju` | `jj undo` | undo the last operation, whatever it was |
| `jol` | `jj op log` | timeline of every operation |
| `jor <op-id>` | `jj op restore` | reset whole repo to that point in time |

### Sync

| Alias | Runs | Use |
|---|---|---|
| `jp` | `git push --bookmark main` | ship main |
| `jpb <name>` | `git push --bookmark <name>` | push a feature bookmark (PRs) |
| `jf` | `git fetch && git import` | pull remote state |

---

## The walkthrough

All flows below were verified live in a practice repo (jj 0.41.0, 2026-07-10) — quoted outputs are real.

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

### 2. Feature you might not merge

```
jnm try dark mode     # change on main; main is untouched
jb experiment-x       # name it so you can find/push it
jpb experiment-x      # optional: push for a PR
```

- Kill it: `ja` — or just walk away; anonymous heads are kept forever, no garbage collection.
- Keep it: rebase + advance main (below).

### 3. Main moved? Rebase

```
jf                    # fetch latest main
jrb                   # rebase your current branch onto main (jrb <dest> for anything else)
jcl                   # any conflicts? (they don't block you)
```

Big difference from Git: **conflicts don't block you.** They're stored inside commits — fix them whenever; `jj resolve` for a tool; `ju` backs out a bad rebase entirely.

Gotcha (hit in the demo): `jrb` rebases the branch you're *sitting on*. To rebase a branch you're not on: `jj rebase -b <bookmark> -d main`.

### 4. True merge (keep both histories)

```
jmg main experiment-x -m "merge experiment-x"
```

A merge in jj is just a new change with 2+ parents. Prefer flow 3 (rebase) for solo work; use `jmg` when both lines matter.

### 5. Undo — the reason to relax

```
ju                    # undo the last operation, whatever it was
jol                   # op log: every operation ever run, with exact args
jor <op-id>           # time-travel the whole repo back to that operation
```

- `ju` undoes **any** operation: a rebase, an abandon, a bookmark move, even a merge. Verified: merged `experiment-x`, ran `ju` → `Undid operation: … new empty commit`, repo exactly as before.
- `jol` shows the args of every op (e.g. `args: jj rebase -b experiment-x -d main`) — grab an id for `jor`.
- `ju` twice = redo. File-level discard: `jj restore <file>`.

**The bottom line:** you can't lose work in jj — every operation is journaled, so experiment freely.

---

# notes

# How jj bookmarks work (and isolating work you might not merge)

In jj, there's no "current branch" concept like Git — you're always sitting "on" a commit, not a branch, and bookmarks (jj's version of Git branches) don't move automatically when you commit. That means isolating speculative work is mostly the *default* behavior, not something you have to set up.

## The mental model

- **Bookmarks** are named pointers to a commit — like Git branches, but they never move on their own. Only `jj bookmark move`/`jj bookmark create`/rebase-driven rewrites move them.
- `main` only advances when you explicitly point it somewhere (`jj bookmark move main --to @-`) or push. Just not doing that keeps your work off `main`.
- Commits you make without a bookmark are "anonymous heads" — jj keeps them around indefinitely (no garbage collection like Git's dangling-commit behavior), so nothing is lost even without a branch name.

## Workflow for changes you might not merge

Start work on top of `main` without touching the `main` bookmark at all:

```bash
jj new main          # new commit stacked on main; main bookmark untouched
# ...edit files...
jj commit -m "experiment: try X"
```

If you abandon the idea: `jj abandon` (or just leave it — it sits as an unreferenced head, doesn't affect anything).

If you want to keep iterating on it and reference it easily (or eventually push it for review), give it a bookmark — this still doesn't touch `main`:

```bash
jj bookmark create experiment-x -r @
```

`main` stays exactly where it was. To later fold it in, you'd rebase/merge onto `main` and move the `main` bookmark yourself; until you do that, the experiment line is completely inert with respect to `main`.

Useful check — list what's diverged from `main`:

```bash
jj log -r 'bookmarks() & ~(main | remote_bookmarks())'
```

## For fuller isolation (e.g. parallel agents/experiments)

Use `jj workspace add <path>` (jj's equivalent of `git worktree`) rather than `git worktree`, since it stays jj-native and colocation-aware.

```bash
jj workspace add ../experiment-x
```

This gives you a separate working directory sharing the same repo/store, so you can hack away without disturbing your main workspace's working-copy commit.

One practical gotcha: if this is a colocated repo (`.git` + `.jj` side by side), avoid mutating plain `git` commands (`checkout`, `branch`, `reset`, etc.) — let `jj` manage refs, since jj treats the working copy itself as a commit rather than using Git's staging/HEAD model.

---

## zshrc source (mirror of ~/.zshrc)

```zsh
## setup
# ji              -> jj git init --colocate
alias ji='jj git init --colocate'
# jr <url>        -> jj git remote add origin <url>
alias jr='jj git remote add origin'

## daily loop
# jn add feature  -> jj new && jj describe -m "add feature"  (start next change, then describe it)
jn() {
  local out exit_code
  out=$(jj new 2>&1 >/dev/null)
  exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    echo "$out" >&2
    return $exit_code
  fi
  jj describe -m "$*"
}
# jnm add feature -> jj new main && jj describe -m "add feature"  (start a change on top of main)
jnm() {
  jj new main || return
  if [[ $# -gt 0 ]]; then
    jj describe -m "$*"
  fi
}
# js              -> jj st
alias js='jj st'
# jd              -> jj diff  (show current working-copy changes)
alias jd='jj diff'
# jm new message  -> jj describe -m "new message"  (update current change's description)
jm() { jj describe -m "$*" }
# jsh [rev]       -> jj show  (description + full diff of any change)
alias jsh='jj show'
# jl              -> jj log; jll adds file change stats
alias jl='jj log'
alias jll='jj log --stat'

## edit history
# je <rev>        -> jj edit  (move working copy into that change; edits amend it in place)
alias je='jj edit'
# jsq             -> jj squash  (fold @ into its parent)
alias jsq='jj squash'
# jsp             -> jj split  (split @ into two changes, interactive)
alias jsp='jj split'
# ja [rev]        -> jj abandon  (drop a change; descendants rebase onto its parent)
alias ja='jj abandon'

## bookmarks (jj's branch names)
# jb mvp3         -> jj bookmark create mvp3 (or `jj bookmark set` if it already exists)
unalias jb 2>/dev/null
jb() {
  local out exit_code
  out=$(jj bookmark create "$@" 2>&1)
  exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    if [[ "$out" == *"already exists"* ]]; then
      jj bookmark set "$@"
      return $?
    fi
    echo "$out" >&2
    return $exit_code
  fi
  [[ -n "$out" ]] && echo "$out"
}
# jbl             -> jj bookmark list
alias jbl='jj bookmark list'
# jbd <name>      -> jj bookmark delete <name>
alias jbd='jj bookmark delete'
# jbm <name> [rev]-> jj bookmark move <name> --to <rev>  (rev defaults to @-)
jbm() { jj bookmark move "$1" --to "${2:-@-}" }
# jmm             -> jj bookmark move main --to @-  (advance main to the change you just sealed)
alias jmm='jj bookmark move main --to @-'

## rebase & merge
# jrb [dest]      -> jj rebase -d <dest>  (dest defaults to main; moves current branch onto it)
jrb() { jj rebase -d "${1:-main}" }
# jmg r1 r2 ...   -> jj new r1 r2  (merge = new change with 2+ parents, e.g. jmg main feature)
alias jmg='jj new'
# jcl             -> list changes with unresolved conflicts
alias jcl='jj log -r "conflicts()"'

## undo — jj's safety net
# ju              -> jj undo  (undo the last operation, whatever it was)
alias ju='jj undo'
# jol             -> jj op log  (every operation ever run; grab an id to restore)
alias jol='jj op log'
# jor <op-id>     -> jj op restore <op-id>  (reset the whole repo to that point in time)
alias jor='jj op restore'

## sync
# jp              -> jj git push --bookmark main
alias jp='jj git push --bookmark main'
# jpb <name>      -> jj git push --bookmark <name>  (push a feature bookmark)
alias jpb='jj git push --bookmark'
# jf              -> jj git fetch && jj git import  (sync from remote)
alias jf='jj git fetch && jj git import'
```
