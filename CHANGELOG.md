# SpringDesk changes

## Intel Preview 0.2.0 — 2026-11-30

Updated base to upstream Vorssaint `3.4.5` with native `x86_64` Intel support:

- Synced upstream Vorssaint `3.4.5` features, including Dynamic Island / Notch integration, Command Bar unit math, Keep Awake charger delay, and updated window switcher / media / clipboard / cleaner improvements.
- Added Intel SMC temperature sensor discovery (`TC*`, `TG*`, `TCGC`, keeping `TC0E`/`TC0F` auxiliary) across `TemperatureSensorSelector`, `SystemMonitor`, `FanControlHardware`, and `SelfTest`/`SensorDump`.
- Kept SpringDesk app name, icon, bundle IDs (`io.github.wjddnwjddn1.springdesk`), self-protection rules, and Intel-only `x86_64-apple-macosx14.0` build target.

## Intel Preview 0.1.0 — 2026-10-23

The inherited bundle version is 3.3.2. This is an unofficial Intel preview, not upstream Vorssaint 3.4.2.

- Separate SpringDesk name, icon, bundle IDs and local signing identity.
- Intel-only build recipe and readable Command/Ctrl/Alt/Shift shortcut labels.
- Experimental basic edge snapping (real desktop behavior remains unconfirmed).
- Updated self-protection rules for cleanup and uninstall.
- Automatic upstream binary updates disabled.
- Full helper suite passed 6,639 checks after rebranding; Intel type check passed.

See ATTRIBUTION.md for upstream project, Intel adaptation, exact base commit and modification notice.
