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
`~/.config/quickshell/lyrics-standalone`.

## One-command install

```sh
curl -fsSL https://raw.githubusercontent.com/jkamkk/lyrics-standalone/main/install.sh | bash
```

(The repository is private for now; this works once it is public. Until
then, clone it manually as below.)

Requirements: **Linux with Wayland and layer-shell support** — Hyprland is
the most complete; other wlroots compositors should work. GNOME (no
layer-shell), X11, Windows and macOS cannot run it. You also need
[Quickshell](https://quickshell.org), `git`, `python3` and `curl`; the
script checks for them and tells you what is missing instead of installing
anything itself. It clones into `~/.config/quickshell/lyrics-standalone`
(or updates that checkout with `git pull` if it is already there).

## Install

1. Install Quickshell (and `curl`, `jq`, `python3`).
2. Clone into your Quickshell config directory:

   ```sh
   git clone <this repo> ~/.config/quickshell/lyrics-standalone
   ```

3. Run it:

   ```sh
   qs -c lyrics-standalone
   ```

   Autostart: add `exec-once = qs -c lyrics-standalone` to your Hyprland
   config, or a systemd user service.

## Dependencies

- **python3** — QRC/KRC decoding and word segmentation scripts.
- **jieba + PyICU** (optional) — dictionary word segmentation for Chinese /
  Japanese lines. Without them segmentation falls back to rule-based cutting:
  `pip install jieba PyICU` (or your distro's packages).
- **Maple Mono NF CN** (optional) — the default lyrics font. The picker has a
  one-click install; without it the system font is used. Any installed font
  can be picked in the settings instead.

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
  `qs -c lyrics-standalone ipc call lyrics toggle`.
- The **gear / source icon** by the title opens the source picker and
  settings (font, translation, cover colour, motion).
- IPC, e.g. for keybinds:

  ```sh
  qs -c lyrics-standalone ipc call lyrics toggle   # show / hide
  qs -c lyrics-standalone ipc call lyrics picker
  qs -c lyrics-standalone ipc call lyrics refresh
  qs -c lyrics-standalone ipc call lyrics use qq        # this song only
  qs -c lyrics-standalone ipc call lyrics source auto   # best provider
  qs -c lyrics-standalone ipc call lyrics sources       # what each found
  qs -c lyrics-standalone ipc call lyrics pin           # keep over windows
  qs -c lyrics-standalone ipc call lyrics resetPosition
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
colour scheme and cover colour can repaint it per track. Edit Desktop, Focus Mode, per-monitor themes/clones and the
cava audio-reactive sway are SekaiPop features and are not included.
