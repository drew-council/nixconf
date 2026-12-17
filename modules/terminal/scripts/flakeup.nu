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

def main [--no-push] {
  check-flake

  nix flake update
  git add flake.lock
  git commit -m "chore: update flake.lock"

  if (not $no_push) {
    git push
  }
}

def "main select" [] {
  check-flake

  let metadata = (nix flake metadata --json | from json)
  let selected = (
    $metadata
    | get locks.nodes.root.inputs
    | columns
    | input list --fuzzy --multi
  )

  nix flake update ...$selected

  git add flake.lock

  let message = match ($selected | length) {
    0 => (err-exit "no selected inputs")
    1 => $"($selected | first): update flake.lock input"
    _ => $"chore: update flake.lock for inputs ($selected | str join ', ')"
  }
  git commit -m $message
}
