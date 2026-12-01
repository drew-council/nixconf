# Link each game's Steam screenshot folder under its game name.
def main [steam: path out: path] {
  mkdir $out
  ls $out | where type == symlink | each {|link| rm $link.name } | ignore

  let libraries = open --raw ($steam | path join steamapps libraryfolders.vdf)
    | parse --regex '"path"\s+"(?<path>[^"]+)"'
    | get path

  for dir in (glob ($steam | path join "userdata/*/760/remote/*/screenshots")) {
    let id = $dir | path dirname | path basename
    let manifest = $libraries
      | each {|lib| $lib | path join steamapps $"appmanifest_($id).acf" }
      | where {|p| $p | path exists }
      | get 0?
    let name = if $manifest == null { $id } else {
      open --raw $manifest
      | parse --regex '"name"\s+"(?<name>[^"]+)"'
      | get 0?.name
      | default $id
      | str replace --all --regex '[/:]' ''
    }
    ^ln -sfn $dir ($out | path join $name)
  }
}
