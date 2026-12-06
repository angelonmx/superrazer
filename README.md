# Super Razer

An endless hill-climb driving game for Android, made to be played without looking at the screen.
It has its own built-in screen reader (speech and touch gestures, off by default), audio-first
gameplay, finger-drive controls, vehicles that unlock by level and challenges, and deep
per-vehicle tuning.

Content: dozens of vehicles (cars, motorbikes, buses, tractors, dragsters, planes that glide, and
electric space cars) with no level cap - the dearest unlock at level 200 and cost over 10 million
coins - plus many stages, endless level challenges with growing coin rewards, per-car odometers,
spatial traffic and obstacle sounds, real recorded weather and engine audio (see NOTICE), and
encrypted .srpbk backups.

A redesign of the open-source game Hill Game, by Angelonmx. Built with Godot 4.7 and GDScript.
Package: `com.angelonmx.superrazer`

## Build

`./build.sh` imports the project, runs the tests and exports a debug APK (see `env.sh` for the
environment variables). Tagged releases are built by GitHub Actions (`.github/workflows/build.yml`).

## License

GNU General Public License v3.0. See `LICENSE`. Third-party notices are in `NOTICE`.
