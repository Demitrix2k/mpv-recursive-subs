# mpv-recursive-subs

Recursive subtitle auto-loader for mpv.

This script finds subtitles in nested subfolders (including structures like `Subs/<video-basename>/`) and auto-loads matching tracks for the currently playing file.

## Features

- Searches subtitle files recursively from the playing video's folder.
- Detects common subtitle roots such as `Sub`, `Subs`, `Subtitle`, and `Subtitles`.
- Supports episode-folder layouts like:
  - `Season 1/Subs/Battlestar.Galactica...S01E02.../<subtitle files>`
- Bounded scan depth and file count to avoid heavy runtime impact.
- Safe error handling with Lua `pcall`.

## Installation

1. Copy `scripts/recursive_subs.lua` to your mpv scripts directory.
2. Copy `script-opts/recursive_subs.conf` to your mpv script-opts directory.

Typical Linux locations:

- `~/.config/mpv/scripts/recursive_subs.lua`
- `~/.config/mpv/script-opts/recursive_subs.conf`

Then restart mpv.

## Configuration

Edit `script-opts/recursive_subs.conf`:

```ini
enabled=yes
max_depth=4
max_files=800
extensions=srt,ass,ssa,vtt,sub,smi,sup,idx,usf
load_all_matches=no
```

### Options

- `enabled`: enable/disable the script.
- `max_depth`: max recursive directory depth.
- `max_files`: safety cap on scanned subtitle files.
- `extensions`: comma-separated subtitle extensions.
- `load_all_matches`: if `yes`, loads all matches; if `no`, loads only the best match.

## Compatibility

- Designed for mpv Lua scripting API.
- Intended to coexist with UI scripts such as uosc.

## Development

Quick syntax check:

```bash
luac -p scripts/recursive_subs.lua
```

## Publish To GitHub

From this project directory:

```bash
git init -b main
git add .
git commit -m "Initial commit: mpv recursive subtitles script"
```

If you use GitHub CLI:

```bash
gh repo create mpv-recursive-subs --public --source=. --remote=origin --push
```

Or create an empty repo in the GitHub web UI, then:

```bash
git remote add origin https://github.com/<your-username>/mpv-recursive-subs.git
git push -u origin main
```
