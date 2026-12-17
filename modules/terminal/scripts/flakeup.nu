#!/usr/bin/env nu

const FLAKE = "./flake.nix"

def err-exit [message: string] {
  print $"(ansi red)($message)(ansi reset)"
  exit 1
}

def check-flake [] {
  if (($FLAKE | path type) != "file") {
    err-exit "no flake.nix file found"
  }
}

def commit-lock [message: string no_push: bool] {
  git add flake.lock
  git commit -m $message

  if (not $no_push) {
    git push
  }
}

# Update all flake inputs, then commit and push flake.lock.
#
# Must be run from the directory containing flake.nix.
@example "update all inputs and push" { flakeup }
@example "update all inputs without pushing" { flakeup --no-push }
def main [
  --no-push # Commit without pushing
] {
  check-flake
  nix flake update
  commit-lock "chore: update flake.lock" $no_push
}

# Fuzzy-pick flake inputs to update, then commit and push flake.lock.
#
# A single input is committed as `<input>: update flake.lock input`.
@example "pick inputs and push" { flakeup select }
@example "pick inputs without pushing" { flakeup select --no-push }
def "main select" [
  --no-push # Commit without pushing
] {
  check-flake

  let selected = (
    nix flake metadata --json
    | from json
    | get locks.nodes.root.inputs
    | columns
    | input list --fuzzy --multi
  )

  let message = match ($selected | length) {
    0 => (err-exit "no selected inputs")
    1 => $"($selected | first): update flake.lock input"
    _ => $"chore: update flake.lock for inputs ($selected | str join ', ')"
  }

  nix flake update ...$selected
  commit-lock $message $no_push
}
