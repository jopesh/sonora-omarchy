# Sonora for Omarchy

Fits the [Sonora](https://github.com/sonorahq/sonora) music player into [Omarchy](https://omarchy.org):

- **A bar widget** (`jopesh.sonora`) that shows what Sonora is playing and opens a now-playing card with transport controls, seeking, shuffle and repeat.
- **A theme** that makes Sonora follow the current Omarchy theme. It repaints live whenever you switch themes.

## Requirements

- Omarchy with the Quickshell-based shell (plugins in `~/.config/omarchy/plugins/`).
- Sonora, installed any way you like (AppImage, Flatpak or package). It needs a desktop entry named `sonora.desktop`, which "Show Sonora" uses to launch or focus it.

## Install

Clone the repo wherever you keep code. The steps below assume `~/Work/sonora-omarchy`; adjust the path if yours differs.

```bash
git clone https://github.com/jopesh/sonora-omarchy.git ~/Work/sonora-omarchy
```

### 1. Bar widget

The repo folder is the plugin. Link it into the shell and put it on the bar:

```bash
ln -s ~/Work/sonora-omarchy ~/.config/omarchy/plugins/jopesh.sonora
omarchy bar put jopesh.sonora --section right
```

Use `--after <widget-id>` instead of `--section` to choose its exact place.

### 2. Theme

Link the template and the hook, then render the theme:

```bash
mkdir -p ~/.config/omarchy/themed ~/.config/omarchy/hooks/theme-set.d
ln -s ~/Work/sonora-omarchy/theme/sonora.json.tpl ~/.config/omarchy/themed/sonora.json.tpl
ln -s ~/Work/sonora-omarchy/hooks/sonora-theme ~/.config/omarchy/hooks/theme-set.d/20-sonora-theme
omarchy theme refresh
```

After that, Sonora has a theme called "Omarchy". Select it once in Sonora under Settings → Appearance, or add this to `~/.config/sonora/settings.toml`:

```toml
[appearance]
theme = "omarchy"
```

From then on it changes every time you change your Omarchy theme.

### Uninstall

```bash
rm ~/.config/omarchy/plugins/jopesh.sonora \
   ~/.config/omarchy/themed/sonora.json.tpl \
   ~/.config/omarchy/hooks/theme-set.d/20-sonora-theme \
   ~/.config/sonora/themes/omarchy.json
```

Then pick another theme in Sonora.

## Using the widget

The widget appears only while Sonora is running. It talks to Sonora over MPRIS (`org.mpris.MediaPlayer2.sonora`).

- **Left click:** open the now-playing card (cover, track, transport, click-to-seek, shuffle, repeat, Show Sonora).
- **Middle click:** play or pause.
- **Right click:** bring Sonora's window back.
- **Mouse wheel:** previous or next track.
- **Keys in the card:** Space/K play or pause, ←/J and →/L previous and next, S shuffle, R repeat, Enter/O show Sonora, Esc close, Tab the next panel.

Sonora doesn't offer Raise or Quit over MPRIS, so "Show Sonora" goes through `omarchy-launch-or-focus` and there is no Quit button.

The strings are in English and German (`i18n/`). Other languages fall back to English.

## How the theme works

`theme/sonora.json.tpl` is an Omarchy template. Every colour in it is a blend of the current theme's background, foreground, accent and red, so light themes work too. Omarchy renders it to `~/.local/state/omarchy/current/theme/sonora.json` on every theme change.

Sonora only reads regular `.json` files from `~/.config/sonora/themes/` and ignores symlinks, so the rendered file can't just be linked there. Instead, the theme-set hook (`hooks/sonora-theme`) copies it in through a temp file and a rename. Sonora watches that folder and repaints by itself, without a restart.

If `omarchy.json` is deleted while Sonora is running, Sonora falls back to another theme and may not switch back when the file returns. Run `omarchy theme refresh` to fix that.

## Development

Validate the real folder, not the link. `omarchy plugin validate` rejects a symlinked plugin path, because its symlink check also matches the link itself:

```bash
omarchy plugin validate ~/Work/sonora-omarchy
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests
```

`MarqueeText.qml` and parts of `NowPlayingCard.qml` and `Sonora.js` come from the Orchard (Apple Music) widget.

## License

MIT
