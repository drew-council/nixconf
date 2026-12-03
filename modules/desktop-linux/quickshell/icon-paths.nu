#!/usr/bin/env nu

# Print a JSON object mapping each icon name to the image file to show for it.
#
# The bar's pickers show many application icons at once.
# Qt resolves a themed icon by probing every directory of the theme,
# which takes milliseconds per icon and blocks the bar while it runs.
# This lists the directories once instead, outside the bar's process.
#
# Icons come from the hicolor theme of every XDG icon directory,
# then from the pixmaps directories.

# Order candidates for a small icon, lower first.
# A raster at least 48 pixels wide scales down cleanly, so the smallest such wins.
# A vector comes next, then the largest smaller raster.
def rank [size: string]: nothing -> int {
  if $size == "scalable" { return 1000 }
  let parsed = $size | parse --regex '^(?<n>\d+)x\d+(@(?<scale>\d+))?$'
  if ($parsed | is-empty) { return 2500 }
  let n = ($parsed.0.n | into int) * ($parsed.0.scale | default "1" | into int)
  if $n >= 48 { $n } else { 2000 - $n }
}

def main [] {
  let data_home = $env.XDG_DATA_HOME? | default ($env.HOME | path join ".local" "share")
  let data_dirs = [$data_home] ++ ($env.XDG_DATA_DIRS? | default "/usr/local/share:/usr/share" | split row ":")

  # <dir>/icons/hicolor/<size>/<context>/<name>.<ext>
  let themed = [($env.HOME | path join ".icons")] ++ ($data_dirs | each { path join "icons" })
    | each {|root| glob --follow-symlinks --no-dir ($root | path join "hicolor" "*" "*" "*.{png,svg}") }
    | flatten
    | each {|file|
      let size = $file | path dirname | path dirname | path basename
      {name: ($file | path parse | get stem) file: $file rank: (rank $size)}
    }
    | where ($it.file | path dirname | path dirname | path basename) != "symbolic"

  let pixmaps = $data_dirs
    | each {|dir| glob --follow-symlinks --no-dir ($dir | path join "pixmaps" "*.{png,svg,xpm}") }
    | flatten
    | each {|file| {name: ($file | path parse | get stem) file: $file rank: 3000} }

  # sort-by is stable, so ties keep the search order of the directories.
  $themed ++ $pixmaps
  | sort-by rank
  | uniq-by name
  | reduce --fold {} {|it acc| $acc | insert $it.name $"file://($it.file)" }
  | to json --raw
}
