# PagerGlance

An animated virtual desktop switcher for the KDE Plasma 6 panel.

<img src="screenshots/PagerGlance.png" alt="PagerGlance screenshot" width="700">

## Features

- Three styles: cards with window previews, dots, or labels
- Click or scroll to switch desktops
- Drag windows from one desktop to another
- Click a window in the preview to activate it
- Animations that can follow your KWin desktop effect: slide, fade or instant
- Middle-click can open Overview, the desktop grid or all windows, or show the desktop
- Add and remove virtual desktops from the right-click menu
- Adjustable rows, spacing, corners, accent color and labels

Desktops can show your current wallpaper as their background. This works only with Plasma's normal image wallpaper, not with video or slideshow wallpapers.

## Requirements

- KDE Plasma 6 with KWin
- `dbus-send` (package `dbus` on Arch), which is normally already installed

## Install

```sh
git clone https://github.com/NulaDev/PagerGlance.git
cd PagerGlance
kpackagetool6 --type Plasma/Applet --install package
```

Then right-click your panel, choose **Add or Manage Widgets…**, and search for **PagerGlance**.

To update, run `git pull`, then the same command with `--upgrade` instead of `--install`, and log out and back in.

To remove it:

```sh
kpackagetool6 --type Plasma/Applet --remove local.pagerglance
```

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
