# Start a T3 Code thread for each fork
# whose patch branch lacks its upstream's latest release.

# An upstream's release job MAY still be committing right after it publishes.
const min_age = 1hr

const provider = "claudeAgent"
const model = "claude-opus-5-5"
const effort = "high"

def main [
  forks: path # JSON list of records: name, upstream, fork, branch, path, skill.
  --only: string # Check only the fork with this name.
  --force # Start a thread even if the release is handled or already the base.
  --dry-run # Print what would start, and start nothing.
] {
  let state = $env.XDG_STATE_HOME?
    | default ($env.HOME | path join .local state)
    | path join fork-release-watch
  mkdir $state

  let failed = open $forks
    | where {|fork| $only == null or $fork.name == $only }
    | each {|fork|
      try {
        check $fork $state $force $dry_run
        null
      } catch {|err|
        print --stderr $"($fork.name): ($err.msg)"
        $fork.name
      }
    }
    | compact
  if ($failed | is-not-empty) { exit 1 }
}

def check [fork: record state: path force: bool dry_run: bool] {
  let release = ^gh api $"repos/($fork.upstream)/releases/latest" | from json
  let tag = $release.tag_name
  # Holds the last tag that needs no new thread.
  # The thread does not push, so the branch itself stays behind until approved.
  let seen = $state | path join $fork.name

  if not $force {
    if ($seen | path exists) and (open --raw $seen | str trim) == $tag { return }
    if (date now) - ($release.published_at | into datetime) < $min_age { return }

    let owner = $fork.fork | split row "/" | first
    # Counts the commits of the tag that the branch lacks.
    let behind = ^gh api $"repos/($fork.upstream)/compare/($tag)...($owner):($fork.branch)" --jq .behind_by
      | into int
    if $behind == 0 {
      if not $dry_run { $tag | save --force $seen }
      return
    }
  }

  if $dry_run {
    print $"($fork.name): would start a thread for ($tag)"
    return
  }

  let base = $"origin/($fork.branch)"
  # Other machines force-push the branch, so the local ref MAY be stale.
  # Anonymous HTTPS, because the unit has no SSH agent for an SSH origin.
  with-env {GIT_TERMINAL_PROMPT: "0"} {
    ^git -C $fork.path fetch --quiet $"https://github.com/($fork.fork)" $"+refs/heads/($fork.branch):refs/remotes/($base)"
  }

  let thread = prompt $fork $release
    | ^t3 thread start $fork.path - --title $"Rebase local patches onto ($tag)" --provider $provider --model $model --option $"effort=($effort)" --worktree $base --branch $"rebase/($tag)"
    | str trim
  $tag | save --force $seen
  print $"($fork.name): started thread ($thread) for ($tag)"
}

def prompt [fork: record release: record] {
  let tag = $release.tag_name
  let branch = $fork.branch
  $"Upstream ($fork.upstream) published ($tag): ($release.html_url)
`($branch)` on the fork \(($fork.fork)\) is not based on it yet.

You are in a fresh worktree on branch `rebase/($tag)`, created from `origin/($branch)`.
A timer started this thread and nobody is watching it. I will read it the next time I log on.

Read `($fork.skill)` and follow it, with these overrides:

- This worktree's branch stands in for `($branch)`, which satisfies the skill's rule that the branch is checked out. Do not touch the main checkout at `($fork.path)` or its local `($branch)`.
- The fork is the `origin` remote and the canonical repository is `upstream`, whatever names the skill uses. Verify both URLs. Fetch `origin ($branch)` and confirm this worktree starts at that tip.
- Do not push anything to any remote, even though the skill says to push without asking. Keep the backup branch local.
- Do not stop to ask questions. Nothing is pushed, so where the skill says to ask first, proceed on your best judgment and put the question in the report. Keep a commit whose relevance is uncertain.
- If the branch already contains ($tag), say so and stop.

End with the skill's report. Lead with what needs my decision: fork commits that upstream made irrelevant, each with the upstream change that replaces it, and commits you kept but doubt. Finish with the exact push commands for me to approve, with the lease pinned to the `origin/($branch)` tip you started from."
}
