# SpringDesk

Unofficial Intel-compatible macOS utility toolkit based on Vorssaint.

This is an independent source fork, not an official Vorssaint release. The repository URL retains the original project name for discoverability; the app uses the separate SpringDesk identity.

## Status

Source-only preview based on HectorPalomeque/vorssaint-utils-intel tag `v3.3.0-intel`, commit `7588c3f6142ba9c6d817052b4d45c3e10eb96d27`. That tag identifies its app version as 3.3.2. This is not the current upstream 3.4.2 release.

Local additions made on 2026-10-23:

- Intel-only build recipe and corrected stale feature-count test (50 to 51).
- Readable Command, Ctrl, Alt and Shift labels in shortcut settings.
- Experimental basic edge snapping with preview and an enable switch.
- Independent SpringDesk app name, icon, bundle and helper identifiers.
- Automatic upstream binary updates disabled.

The previously installed Intel build passed 6,639 helper checks and its app selftest. Edge-zone geometry passed 43 checks. The renamed public source also passed all 6,639 helper checks and a full Intel type check. Desktop interaction remains separately unverified.

Modifier dragging has been reported working locally. Automatic edge snapping remains experimental and has not been confirmed working in real interaction. Intel preview app downloads are published under GitHub Releases. Each release includes the exact source snapshot and build scripts.

## Requirements

- Intel Mac running macOS 14 or later.
- Xcode Command Line Tools with a compatible macOS SDK.
- Local builds are ad-hoc signed and are not Apple-notarized.

## Download

Get the Intel ZIP from [Releases](https://github.com/wjddnwjddn1/Vorssaint/releases). Extract SpringDesk.app and drag it into Applications. This independent build is ad-hoc signed, not Apple-notarized; macOS may require an explicit user decision in Privacy & Security. No system-wide Gatekeeper changes are needed.

Do not replace the customized Vorssaint app automatically: SpringDesk uses a separate settings and permissions domain.

## Build without installing

```sh
swift Tools/MakeBrand.swift
zsh build.sh
"build/stage/SpringDesk.app/Contents/MacOS/SpringDesk" --selftest
```

The Intel recipe compiles the app, generates icon assets and assembles the app bundle. `--dev` uses an independent preferences domain. Keep the original installed app until you have checked this build. Do not use `--install` without inspecting its replacement behavior first.

The helper tests can be run with `zsh build.sh --test`. This clears `build/`, so run tests before building the app.

macOS controls Accessibility, screen capture and other permissions. Enable only the features and permissions you need. Sensor and fan compatibility depends on hardware; fan control is not validated here.

## License and attribution

GPL-3.0-or-later. Preserve existing copyright notices. See [LICENSE](LICENSE), [ATTRIBUTION.md](ATTRIBUTION.md) and the retained upstream [TRADEMARKS.md](TRADEMARKS.md).
