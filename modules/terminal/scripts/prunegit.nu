#!/usr/bin/env nu

# Force-delete local branches that no longer exist on the default remote,
# removing any linked worktrees that have them checked out.
# Use `complete` for external commands so Nushell doesn't abort with a
# pipeline error when git exits non-zero.

def git-lines [message: string command: closure] {
  let result = (do $command | complete)

  if ($result.exit_code != 0) {
    let stderr = ($result.stderr | default "" | str trim)
    let detail = if ($stderr | is-empty) { "git command failed" } else { $stderr }
    print -e $"($message): ($detail)"
    exit $result.exit_code
  }

  $result.stdout | default "" | lines
}

# Drop records for worktrees whose directories are already gone.
git-lines "Unable to prune worktrees" {|| ^git worktree prune } | ignore

let local = (
  git-lines "Unable to list local branches" {||
    ^git for-each-ref --format='%(refname:short)' refs/heads/
  }
)

let remote = (
  git-lines "Unable to list remote branches" {||
    ^git ls-remote --heads
  } | each {|line|
    $line | split row "\trefs/heads/" | get 1
  }
)

let current = (
  git-lines "Unable to determine current branch" {||
    ^git branch --show-current
  }
  | get 0?
  | default ""
)

# The first entry is the main worktree, which cannot be removed.
let worktrees = (
  git-lines "Unable to list worktrees" {||
    ^git worktree list --porcelain
  }
  | split list ""
  | where {|block| $block | is-not-empty }
  | each {|block|
    let fields = ($block | parse "{key} {value}" | transpose -r -d)
    {
      path: $fields.worktree
      branch: ($fields.branch? | default "" | str replace -r '^refs/heads/' '')
    }
  }
)
let main_branch = ($worktrees | get 0?.branch | default "")
let linked = ($worktrees | skip 1)

let candidates = (
  $local
  | where {|branch|
    $branch not-in [$current $main_branch] and $branch not-in $remote
  }
  | each {|branch|
    {
      branch: $branch
      worktree: ($linked | where branch == $branch | get path | get 0? | default "")
    }
  }
)

if ($candidates | is-empty) {
  print "No local branches to remove."
  exit 0
}

let selected = (
  try {
    $candidates
    | input list --multi "Select branches to delete"
  } catch {
    null
  }
)

if ($selected | is-empty) {
  print "Nothing selected."
  exit 0
}

for item in $selected {
  if ($item.worktree | is-not-empty) {
    # Double force also removes locked worktrees.
    let result = (^git worktree remove --force --force $item.worktree | complete)

    if ($result.exit_code != 0) {
      let stderr = ($result.stderr | default "" | str trim)
      print $"Skipping ($item.branch): ($stderr)"
      continue
    }

    print $"Removed worktree ($item.worktree)"
  }

  let result = (^git branch -D $item.branch | complete)

  if ($result.exit_code == 0) {
    print ($result.stdout | default "" | str trim)
  } else {
    let stderr = ($result.stderr | default "" | str trim)
    print $"Skipping ($item.branch): ($stderr)"
  }
}
