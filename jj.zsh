# JJ (Jujutsu) shell setup — sourced from ~/.zshrc
# All jj aliases and functions live here, next to the JJ docs in this repo.

# completions
source <(COMPLETE=zsh jj)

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
# jbc [name]      -> jj diff --from main --to <name>  (what a bookmark adds vs main; name defaults to @)
jbc() { jj diff --from main --to "${1:-@}" }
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
# jp              -> jj git push --allow-empty-description --bookmark main
alias jp='jj git push --allow-empty-description --bookmark main'
# jpb <name>      -> jj git push --allow-empty-description --bookmark <name>  (push a feature bookmark)
alias jpb='jj git push --allow-empty-description --bookmark'
# jf              -> jj git fetch && jj git import  (sync from remote)
alias jf='jj git fetch && jj git import'
