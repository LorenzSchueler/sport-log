<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="icon-dark.png">
    <img src="icon.png" height="100">
  </picture>
</p>

<h1 align="center">Sport Log</h1>

![](https://img.shields.io/github/actions/workflow/status/LorenzSchueler/sport-log/rust.yml?branch=main&label=Rust%20CI)
![](https://img.shields.io/github/actions/workflow/status/LorenzSchueler/sport-log/flutter.yml?branch=main&label=Flutter%20CI)
![](https://img.shields.io/github/actions/workflow/status/LorenzSchueler/sport-log/sql.yml?branch=main&label=SQL%20CI)
![](https://img.shields.io/github/license/LorenzSchueler/sport-log)
![](https://img.shields.io/github/contributors/LorenzSchueler/sport-log)

Sport Log is an open source app for tracking strength training, metcons and outdoor activities.
It works offline and without an account, or syncs between devices through a server you can host yourself.

<p>
  <img src="sport-log-client/screenshots/timeline.png" width="18%">
  <img src="sport-log-client/screenshots/strength_details.png" width="18%">
  <img src="sport-log-client/screenshots/metcon_session_details.png" width="18%">
  <img src="sport-log-client/screenshots/cardio_details.png" width="18%">
  <img src="sport-log-client/screenshots/map_satellite_3d.png" width="18%">
</p>

[All Screenshots](sport-log-client/SCREENSHOTS.md)

## 🥕 Features

- 🏋️ track strength metrics (input of sets and reps)
- 💯 track metcons (enter scores for predefined or user defined workouts)
- 🏃 GPS tracking for outdoor activities (supports tracking 👣 cadence & 💓 heart rate and 🗣️ voice feedback & 🥁 metronome)
- 🏞 plan routes in advance and use them when tracking (also supports import/ export as GPX)
- 📝 add diary entries
- 📊 statistics about workouts including 🏅 records, 📈 charts, splits and much more
- 🗺️ map with different styles (⛺ outdoor, 🚗 street, 🛰️ satellite) with support for 🌍 3D, ⛰️ hill shading and 📐 slope angles
- 💾 download offline maps
- ⏱️ timer with different modes (timer, interval, stopwatch)
- 🚴 create new movements
- 🗓️ schedule tasks to be executed by action providers on server
- 🔁 auto synchronization & multi device support & offline support
- 🛈 open REST API (server) & export of all data as SQLite DB (client)
- 🔓 open source and ad-free

## 🏛 Project Structure

Sport Log consists of an app written in 🐦 Flutter together with a server backend written in 🦀 Rust.
Additionally, there are action providers which can perform scheduled actions like importing or exporting data from other sources or providing automated reservations on other platforms.
The client and action providers communicate with the server via a REST API.
The client has its own database in order to allow offline use. It synchronizes with the server when connectivity is available.

The repository is structured as follows:

- [sport-log-client](sport-log-client) Flutter app
- [migrations](migrations) SQL files and methods for server database
- [sport-log-server](sport-log-server) central server backend
- [sport-log-types](sport-log-types) Rust types used in all Rust crates
- [sport-log-derive](sport-log-derive) Rust macros used in [sport-log-types](sport-log-types) and [sport-log-server](sport-log-server)
- [sport-log-scheduler](sport-log-scheduler) responsible for creating action events from action rules, deleting old action events and for garbage collection
- [sport-log-ap-utils](sport-log-ap-utils) helper functions for Rust action providers
- [sport-log-action-provider-boxbase-login](sport-log-action-provider-boxbase-login) reserves spots in boxbase classes and saves the wod of reserved group classes

## 📖 Documentation

Refer to [server docs](sport-log-server/README.md), [client docs](sport-log-client/README.md) and [synchronization docs](SYNCHRONIZATION.md).

## 🤝 Contributing

We would be grateful for any Issues and PRs.

For questions please use the [discussions](https://github.com/LorenzSchueler/sport-log/discussions).

## ⚖ License

[GPL-3.0 License](LICENSE)
