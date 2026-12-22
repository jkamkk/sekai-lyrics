# Desktop Lyrics (standalone)

Word-by-word desktop lyrics for [Quickshell](https://quickshell.org), split out
of the SekaiPop shell so it runs on its own — no SekaiPop needed.

Sticker-style word-timed rendering, ten lyric providers (Apple Music via Spicy
Lyrics, QQ, Kugou, Kuwo, NetEase, Boidu, LyricsPlus, LRCLIB, YouTube Music,
SimpMusic), a grouped source picker with per-song pinning and manual search,
translations (source first, machine fallback), Simplified/Traditional
conversion, a lyrics font picker, and cover-colour theming.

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

- **Drag** the lyrics to move them; drag the **bottom-right corner** (it
  lights up on hover) to resize. Position and size are remembered.
- The **gear / source icon** by the title opens the source picker and
  settings (font, translation, cover colour, motion).
- IPC, e.g. for keybinds:

  ```sh
  qs -c lyrics-standalone ipc call lyrics toggle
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

## Notes

Split from SekaiPop's lyrics widget. The theme is fixed to SekaiPop's default
palette (dark follows the system colour scheme) and cover colour can repaint
it per track. Edit Desktop, Focus Mode, per-monitor themes/clones and the
cava audio-reactive sway are SekaiPop features and are not included.
