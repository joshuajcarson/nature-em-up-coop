# Launch a host and a client on this PC for manual co-op testing.
#   tools/run_coop_local.ps1 [-Godot path\to\godot.exe]
# Window 1: in the menu pick Host co-op. Window 2: pick Join (127.0.0.1). Use a gamepad in one window.
param([string]$Godot = $(if ($env:GODOT) { $env:GODOT } else { "godot" }))
$root = Split-Path -Parent $PSScriptRoot
Start-Process $Godot -ArgumentList "--path", "`"$root`"", "--position", "0,40", "--resolution", "960x540"
Start-Process $Godot -ArgumentList "--path", "`"$root`"", "--position", "970,40", "--resolution", "960x540"
