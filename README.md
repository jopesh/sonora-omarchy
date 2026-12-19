# Sonora for Omarchy

Two pieces that fit the [Sonora](https://github.com/sonorahq/sonora) music player into Omarchy.

## Bar widget (`john.sonora`)

The folder itself is the plugin. It's linked into the shell:

```bash
ln -s ~/Work/sonora-omarchy ~/.config/omarchy/plugins/john.sonora
omarchy bar put john.sonora --after john.orchard
```

It shows only while Sonora runs, and talks to Sonora over MPRIS (`org.mpris.MediaPlayer2.sonora`).

- **Left click:** open the now-playing card (cover, track, transport, click-to-seek, shuffle, repeat, Show Sonora).
- **Middle click:** play or pause.
- **Right click:** bring Sonora's window back.
- **Mouse wheel:** previous or next track.
- **Keys in the card:** Space/K play or pause, ←/J and →/L previous and next, S shuffle, R repeat, Enter/O show Sonora, Esc close, Tab the next panel.

Sonora doesn't offer Raise or Quit over MPRIS, so "Show Sonora" goes through `omarchy-launch-or-focus`, and there is no Quit button.

`omarchy plugin validate` rejects the link path (its symlink check also matches the link it's given as the folder itself); validate the real folder instead:

```bash
omarchy plugin validate ~/Work/sonora-omarchy
```

Tests: `QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests`

## Theme (`theme/sonora.json.tpl` and `hooks/sonora-theme`)

An Omarchy template that turns the current theme's palette into a Sonora theme named "Omarchy". Every colour is a blend of the theme's own background, foreground, accent and red, so light themes work too.

Sonora reads only regular `.json` files from `~/.config/sonora/themes/` and skips symlinks, so the rendered file can't simply be linked there. A theme-set hook copies it in instead, through a temp file and a rename. Sonora watches the folder and repaints on its own, with no restart.

```bash
ln -s ~/Work/sonora-omarchy/theme/sonora.json.tpl ~/.config/omarchy/themed/sonora.json.tpl
ln -s ~/Work/sonora-omarchy/hooks/sonora-theme ~/.config/omarchy/hooks/theme-set.d/20-sonora-theme
omarchy theme refresh
```

Then select it once, either in Sonora's Appearance settings or with `theme = "omarchy"` under `[appearance]` in `~/.config/sonora/settings.toml`. The theme's id is the file name without `.json`.

If the file is deleted while Sonora runs, Sonora falls back to another theme and may not switch back when the file returns; running the hook again (or `omarchy theme refresh`) brings it back.
