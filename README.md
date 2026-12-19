# I have just found out you can set custom modes via cosmic-randr in the command line, this is still useful if you want a GUI for it but tbh just use the CLI.


# COSMIC custom display modes

Patches that let COSMIC use resolutions and aspect ratios your display does not advertise.

| Patch | Change | License (same as upstream) |
|---|---|---|
| `cosmic-comp-custom-modes.patch` | Generates CVT-RB2 timings for unlisted modes | GPL-3.0-only |
| `cosmic-randr-custom-modes.patch` | Sends custom mode requests | MPL-2.0 |
| `cosmic-settings-custom-modes.patch` | Adds a "Custom resolution" field to Displays | GPL-3.0-only |

Unofficial, and not affiliated with System76. These patches were written with an AI assistant (Claude).

## Status

Compiled, and the timing unit tests pass, against these upstream commits: cosmic-comp `d779265`, cosmic-randr `51d8089`, cosmic-settings `5892138`. They also applied cleanly to `epoch-1.12.0`. my use case for this is full resolution virtual display streaming with Sunshine and Moonlight, this has been tested and works with my setup.

## Install (Fedora, cosmic-epoch COPR, distrobox)

The script builds in a rootless Fedora distrobox of the same release as the host, then installs over the packaged binaries.

```fish
sudo dnf copr enable ryanabx/cosmic-epoch
sudo dnf install cosmic-desktop
sudo dnf upgrade --refresh

git clone https://github.com/MythicHH/cosmic-custom-modes
fish cosmic-custom-modes/cosmic-custom-modes.fish YOUR_BOX
```

Reboot afterwards. Run the script again after upgrading any of the three packages.

## Use

Type `2560x1080` or `2560x1080@60` in Settings → Displays → Custom resolution and press Enter, or run:

```fish
cosmic-randr mode DP-1 2560 1080 --refresh 60
```

The terminal command has no automatic revert. A display or driver may reject some modes.

## Recovery

From a TTY (Ctrl+Alt+F3), then reboot:

```fish
sudo dnf reinstall cosmic-comp cosmic-randr cosmic-settings
rm ~/.local/state/cosmic-comp/outputs.ron
```
