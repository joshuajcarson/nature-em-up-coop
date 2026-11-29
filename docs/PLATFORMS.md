# Platforms, Steam Deck, and the road to Steam

## Targets

| Platform | Status | Notes |
|---|---|---|
| Windows | Developed and tested here; built by CI | Unsigned: SmartScreen warns until code signing is set up |
| Linux | Built and smoke-tested by CI | Same binary family the Steam Deck runs |
| macOS (Intel + Apple Silicon) | **To do:** not built by CI yet | See "To do: macOS builds" below |
| Steam Deck | Designed for it, unverified | See the checklist below |
| Web | Possible later | Godot web export; ENet doesn't run in browsers, so web would need WebRTC/WebSocket netcode |

The project uses the **GL Compatibility** renderer, which runs on older GPUs, Macs and the Deck, and keeps a web export open.

## CI/CD (`.github/workflows/build.yml`)

- **CI:** every push and pull request installs the official Godot (checksum-verified) on Linux and runs
  the art pipeline test plus the full `tools/check.sh` (palette, parse, keyboard + gamepad and visibility
  end-to-end tests, solo bot win, 2-peer co-op bot win).
- **Dev builds:** every push to `main` that passes exports Windows and Linux (`tools/ci/export.sh`),
  plays a bot run in the exported Linux binary, and publishes (`tools/ci/publish_dev_release.sh`):
  - a numbered pre-release, `dev-N` (the newest 10 are kept);
  - the rolling **`dev-latest`** pre-release. Its page and file links never change, so it's the one to share:
    `https://github.com/joshuajcarson/nature-em-up-coop/releases/tag/dev-latest`,
    or direct `.../releases/download/dev-latest/NatureEmUp-windows.zip` and `NatureEmUp-linux.zip`.
- These are playtest builds, deliberately separate from a future "real" release process.
- Godot's version is pinned by `GODOT_VERSION` in the workflow; keep it equal to the editor you develop with.

### To do: macOS builds

Godot can export a macOS `.app` from Linux CI, but only ad-hoc signed. On Apple Silicon, a downloaded
ad-hoc app is reported as "damaged" until the player runs `xattr -cr` on it in Terminal, which is too fiddly
to hand to friends, and nobody here can test it on a Mac yet. To do it properly:

1. Join the Apple Developer Program (99 USD/yr) for a Developer ID certificate.
2. Add a macOS preset and a `macos-latest` job that signs and notarizes (store the certificate and an
   app-specific password as repository secrets).
3. Have someone with a Mac confirm the build opens without warnings.

### Exporting by hand

1. In Godot: *Editor → Manage Export Templates → Download*.
2. *Project → Export*: the Windows Desktop and Linux presets are committed in `export_presets.cfg`
   (they include `art/*.json`, which the palette needs at runtime). Or run `GODOT=<godot> tools/ci/export.sh`.

## Co-op networking

- **Model:** host-authoritative, 1–4 players. The host simulates enemies, damage, cleansing and score.
  Each player moves their own character (no movement lag), and everything else is streamed from the host.
  The map is generated from a shared seed, so only changes cross the network.
- **Now:** direct connect over ENet (UDP 24680). The host may need to forward that port.
- **Steam release:** add [GodotSteam](https://godotsteam.com) (MIT) and swap in its Steam networking peer.
  That gives friend invites, lobbies and NAT traversal through Valve's relay, and no port forwarding.
  Keep the ENet path for non-Steam builds (itch.io, GitHub releases, source builds).

## Steam Deck without owning one

The Deck runs Linux builds natively (or Windows builds through Proton). Valve's **Deck Verified** review
tests the game on real hardware once it's on Steam, so the goal now is to meet their criteria early:

| Valve criterion | How this project handles it | How to check without a Deck |
|---|---|---|
| Runs at 1280×800 (or 1280×720) | 320×180 base, 4× scale, `expand` aspect fills 16:10 | `godot --path . --resolution 1280x800` |
| Full controller support, including menus | All actions bound to gamepad; menus use focus (d-pad + A, B to back out) | `--e2e=input` drives the menu and every game action with simulated gamepad and keyboard input on every check; then play a full run on a real gamepad |
| Controller glyphs | Text currently lists both keys and buttons | TODO: swap in button icons when a gamepad is the last device used |
| Legible text (min ~9 px at 1280×800) | Smallest UI font renders at about 24 px | `--e2e=visible` checks nothing is cut off or overlapping at 13 resolutions (16:9, 16:10, 4:3, 5:4, 21:9); screenshot at 1280×800 (see below) |
| No keyboard required for text entry | The Join IP field needs typing | Steam invites (GodotSteam) remove the need. Until then, Steam's on-screen keyboard (Steam + X) |
| No launcher, sensible default settings | Boots straight to the menu | |
| Performance | Tiny 2D scene | Linux build on any low-end PC or VM |

Deck-resolution screenshots without opening a window yourself (Godot's movie writer):

```
godot --path . --resolution 1280x800 --write-movie shot.png --fixed-fps 30 --quit-after 600 -- --autotest
```

For the closest emulation: run the Linux export under Steam's **Big Picture mode** with only a gamepad.
Or install SteamOS / HoloISO in a VM, or on an old PC. A friend's Deck plus a Steam playtest key is the final check.

## Open source and free on Steam: how others did it

Projects that are open source and **free on Steam**: *Battle for Wesnoth*, *OpenTTD*, *Endless Sky*,
*Teeworlds*, *Zero-K*. Open source but **paid** on Steam (also viable): *Mindustry*, *Shattered Pixel Dungeon*.

The pattern they share, and how it maps here:

1. **Code under an open license.** Ours is MIT. Unlike GPL, MIT has no conflict with the proprietary Steamworks SDK,
   so GodotSteam can ship in the Steam build without a linking exception.
2. **Assets under a separate license**, usually Creative Commons (CC BY-SA 4.0 or CC BY 4.0). Ours is CC BY 4.0
   (`ASSETS-LICENSE`), the art equivalent of MIT: reuse anywhere with credit.
3. **Name and logo kept as trademarks**, so forks can't publish under the same name on Steam. Note it in the README when there's a logo.
4. **Steam integration is optional.** Source builds run without Steam; the Steam depot is just another export.
5. **Release mechanics:** Steam Direct fee (100 USD per app), store page, content survey, build uploads with SteamCMD.
   Mark the app *Free to Play*. Nothing about being open source changes the process.

### AI-generated art: two things to plan for

- **Steam disclosure:** Valve's content survey asks about AI-generated content and how it's used. Answer truthfully.
  `art/forge_log.jsonl` records every generated asset's prompt, seed and model, so the answer can be precise.
- **Copyright:** in the US, purely AI-generated images likely aren't copyrightable by themselves. Human edits
  (hand-cleaning, composition) strengthen the claim. For an open-source free game this mostly matters for the
  assets license above, so prefer hand-cleaned assets for anything iconic (characters, logo).
