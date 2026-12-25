# Desktop Lyrics (standalone)

Word-by-word desktop lyrics for [Quickshell](https://quickshell.org), split out
of the SekaiPop shell so it runs on its own — no SekaiPop needed.

Sticker-style word-timed rendering, ten lyric providers (Apple Music via Spicy
Lyrics, QQ, Kugou, Kuwo, NetEase, Boidu, LyricsPlus, LRCLIB, YouTube Music,
SimpMusic), a grouped source picker with per-song pinning and manual search,
translations (source first, machine fallback), Simplified/Traditional
conversion, a lyrics font picker, and cover-colour theming.

## Install with npx

```sh
npx sekai-lyrics
```

Needs Node.js. The npm package is only an installer; it runs the same
`install.sh` as below, which clones this repository into
`~/.config/quickshell/sekai-lyrics`.

## One-command install

```sh
curl -fsSL https://raw.githubusercontent.com/jkamkk/sekai-lyrics/main/install.sh | bash
```

Requirements: **Linux with Wayland and layer-shell support** — Hyprland is
the most complete (pin/focus behaviour and the cursor probe are
Hyprland-native); other wlroots compositors should work with those parts
degraded. GNOME (no layer-shell), X11, Windows and macOS cannot run it.
The script checks every dependency below and, if any is missing, prints
the exact install commands for your distro and stops — it never runs sudo
itself. It clones into `~/.config/quickshell/sekai-lyrics`
(or updates that checkout with `git pull` if it is already there).
Re-running the installer to update also restarts the widget if it is
already running (systemd user service or started manually), so the new
code takes effect immediately; if it is already up to date, the running
widget is left alone.

## Install

1. Install the required dependencies below.
2. Clone into your Quickshell config directory:

   ```sh
   git clone https://github.com/jkamkk/sekai-lyrics.git ~/.config/quickshell/sekai-lyrics
   ```

3. Run it:

   ```sh
   qs -c sekai-lyrics
   ```

   Autostart: add `exec-once = qs -c sekai-lyrics` to your Hyprland
   config, or a systemd user service.

## Dependencies

Required for the full effect (the installer checks all of these):

| Dependency | What it does |
|---|---|
| [Quickshell](https://quickshell.org) (`qs`) | the shell itself |
| `cava` | audio tap: beat pulse, sway and climax effects |
| `python3` + `jieba` + `PyICU` | QRC/KRC decoding; Chinese/Japanese dictionary word segmentation |
| `curl` | lyric providers fetch over curl |
| `git` | installer clone/update |
| `jq` | cached-provider lookup |
| PipeWire + WirePlumber (`pw-dump`, `wpctl`) | output-latency compensation |
| `util-linux` (`setpriv`), `fontconfig` (`fc-list`) | process cleanup, font detection |
| Google Sans Flex font | UI text (free on Google Fonts, SIL OFL; drop the .ttf in `~/.local/share/fonts`) |
| Material Symbols Rounded font | icon fallback (Arch: `ttf-material-symbols-variable`; other distros: download the .ttf from google/material-design-icons into `~/.local/share/fonts`) |

On Arch, one line covers most of it:

```sh
sudo pacman -S --needed quickshell cava python python-jieba python-pyicu curl git jq wireplumber pipewire util-linux fontconfig ttf-material-symbols-variable
```

Optional:

- **Hyprland** (`hyprctl`) — cursor probe and pin/focus behaviour;
  other wlroots compositors run with those parts degraded.
- **Maple Mono NF CN** — the default lyrics font. Not installed by the
  installer: the settings font picker installs it in one click (or AUR
  `maplemono-nf-cn`); without it the system font is used, and any installed
  font can be picked instead.
- **matugen** — if a matugen colours file exists the palette follows it
  (see below); without it the built-in palette is used.
- **gsettings** (glib2) — lets the auto appearance follow the system
  colour scheme; without it, pick light/dark in the settings.

Apple Music (Spicy Lyrics) needs your own API key: the picker walks you
through getting one. It is stored only in
`~/.config/lyrics-standalone/settings.json`. Without a key that source is
skipped; the other nine need no key. Several providers use unofficial
endpoints and can break or rate-limit; the picker shows those states.

## Use

- The card is locked in place. Turn on **Layout mode** in the lyrics
  settings (or `ipc call lyrics layout true`) to drag it and resize from
  the bottom-right corner diamond, with centre guides and snap; turn it
  off to lock again. Position and size are remembered. The cream minus
  badge on the top-left corner hides the widget; bring it back with
  `sekai-lyrics ipc call lyrics toggle`.
- The **gear / source icon** by the title opens the source picker and
  settings (font, translation, cover colour, motion).
- IPC, e.g. for keybinds:

  ```sh
  sekai-lyrics ipc call lyrics toggle   # show / hide
  sekai-lyrics ipc call lyrics picker
  sekai-lyrics ipc call lyrics refresh
  sekai-lyrics ipc call lyrics use qq        # this song only
  sekai-lyrics ipc call lyrics source auto   # best provider
  sekai-lyrics ipc call lyrics sources       # what each found
  sekai-lyrics ipc call lyrics pin           # keep over windows
  sekai-lyrics ipc call lyrics resetPosition
  ```

State lives in `~/.local/state/lyrics-standalone/`, the lyrics cache in
`~/.cache/lyrics-standalone/` — separate from any SekaiPop install.

## Matugen colours

If a [matugen](https://github.com/InioX/matugen) colours file exists, the
widget derives its palette from it instead of the built-in one, and follows
the file as it changes. It looks at, in order:

1. `~/.cache/matugen/colors.json` (`$XDG_CACHE_HOME/matugen/colors.json`)
2. `~/.config/matugen/colors.json` (`$XDG_CONFIG_HOME/matugen/colors.json`)

No file, or a file it cannot parse, means the built-in palette — nothing to
configure and no switch. Cover colour still repaints over the palette per
track, and the light / dark / auto appearance setting works as before.

Expected format: `dark` and `light` objects of Material You role colours as
hex strings (a top-level `colors` wrapper, `{ "hex": ... }` values and
camelCase role names are also accepted). With matugen, add a template that
writes that shape, e.g. `~/.config/matugen/templates/lyrics.json`:

```json
{
  "dark": {
    "primary": "{{colors.primary.dark.hex}}",
    "on_primary": "{{colors.on_primary.dark.hex}}",
    "primary_container": "{{colors.primary_container.dark.hex}}",
    "secondary": "{{colors.secondary.dark.hex}}",
    "secondary_container": "{{colors.secondary_container.dark.hex}}",
    "tertiary": "{{colors.tertiary.dark.hex}}",
    "inverse_primary": "{{colors.inverse_primary.dark.hex}}",
    "outline": "{{colors.outline.dark.hex}}"
  },
  "light": {
    "primary": "{{colors.primary.light.hex}}",
    "primary_container": "{{colors.primary_container.light.hex}}",
    "secondary_container": "{{colors.secondary_container.light.hex}}",
    "surface": "{{colors.surface.light.hex}}",
    "surface_variant": "{{colors.surface_variant.light.hex}}"
  }
}
```

and register it in `~/.config/matugen/config.toml`:

```toml
[templates.lyrics]
input_path = '~/.config/matugen/templates/lyrics.json'
output_path = '~/.cache/matugen/colors.json'
```

## Notes

Split from SekaiPop's lyrics widget. The theme is a baked-in cover palette
unless matugen colours are present (see above); dark follows the system
colour scheme and cover colour can repaint it per track. The cava
audio-reactive effects (beat pulse, sway, climax) are included and need
`cava` installed. Edit Desktop, Focus Mode and per-monitor themes/clones
are SekaiPop features and are not included.
