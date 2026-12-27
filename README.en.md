<div align="center">
    <img width="200" height="200" src="assets/images/logo/logo.png" alt="PiliPlus logo">
    <h1>PiliPlus</h1>
</div>

<div align="center">

[中文](README.md) | English

![GitHub repo size](https://img.shields.io/github/repo-size/bggRGjQaUbCoE/PiliPlus)
![GitHub Repo stars](https://img.shields.io/github/stars/bggRGjQaUbCoE/PiliPlus)
![GitHub all releases](https://img.shields.io/github/downloads/bggRGjQaUbCoE/PiliPlus/total)

</div>

<div align="center">
    <p>A third-party Bilibili client built with Flutter</p>

<img src="assets/screenshots/510shots_so.png" width="32%" alt="PiliPlus mobile screenshot" />
<img src="assets/screenshots/174shots_so.png" width="32%" alt="PiliPlus mobile screenshot" />
<img src="assets/screenshots/850shots_so.png" width="32%" alt="PiliPlus mobile screenshot" />
<br/>
<img src="assets/screenshots/main_screen.png" width="96%" alt="PiliPlus desktop screenshot" />
<br/>
</div>

<br/>

## BTR playback acceleration

BTR (Bilibili-thread-ripper) playback acceleration from `feature/cdn-btr-acceleration` has been merged into `main`, using the existing media_kit/mpv player.

- BTR is enabled by default. Toggle “BTR 多线程加速” under Settings → Audio & video settings or in the playback page's More menu. Audio and video share a connection budget, with automatic or manual concurrency settings.
- Supports ordinary DASH videos and eligible episodes. Episode acceleration can be disabled separately; DRM and trial content, live streams, local files, and offline downloads retain their existing handling.
- Uses the overseas CDN candidate pool by default, including education-network and Huawei cloud nodes, with an option to use mainland nodes. Disabling BTR resumes direct playback at the current position and preserves play/pause state and saved CDN settings.
- Direct CDN auto-selection is available separately (disabled by default). Adaptive playback buffering is enabled by default and expands the forward cache based on bitrate, playback speed, and buffer duration while preserving manual buffer settings.

See [CDN selection, playback buffering, and BTR](docs/thread-ripper.md) (Chinese) for settings, coverage, tests, and sources, and [NOTICE](NOTICE) for attribution and licensing.

## Download

Download the Android ARM64 APK, Windows x64 installer, or portable Windows x64 ZIP with BTR from [this fork's releases](https://github.com/ahdiua/PiliPlus/releases). For other platforms, build locally or use an [upstream release](https://github.com/bggRGjQaUbCoE/PiliPlus/releases).

This fork's in-app update checks use only the [latest official release](https://github.com/ahdiua/PiliPlus/releases/latest). Releases are published by pushing a tag by hand: the upstream version, `F`, and an optional fork release number, for example `2.2.1F` or `2.2.1F.1`; append `-pre` for a prerelease. To sync upstream, manually run **Sync upstream** in Actions; it only merges and pushes `main` and never publishes. See the [release policy](docs/releases.md) (Chinese).

## Disclaimer

PiliPlus is a personal project developed for educational purposes, intended only for learning and testing. Please delete it within 24 hours of downloading.
All APIs used were collected from the official website. This project does not provide any cracked content.

Credit to the original project: [guozhigq/pilipala](https://github.com/guozhigq/pilipala).
Credit to the upstream project: [orz12/PiliPalaX](https://github.com/orz12/PiliPalaX).
This repository makes more extensive changes. Thank you to the original authors for sharing their work as open source.

Thank you for using PiliPlus.

## Acknowledgements

- [bilibili-API-collect](https://github.com/SocialSisterYi/bilibili-API-collect)
- [flutter_meedu_videoplayer](https://github.com/zezo357/flutter_meedu_videoplayer)
- [media-kit](https://github.com/media-kit/media-kit)
- [dio](https://pub.dev/packages/dio)
- And others

## Star History

<a href="https://star-history.dera.page/#bggRGjQaUbCoE/PiliPlus&Date">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://star-history.dera.page/svg?repos=bggRGjQaUbCoE/PiliPlus&type=Date&theme=dark" />
   <source media="(prefers-color-scheme: light)" srcset="https://star-history.dera.page/svg?repos=bggRGjQaUbCoE/PiliPlus&type=Date" />
   <img alt="Star History Chart" src="https://star-history.dera.page/svg?repos=bggRGjQaUbCoE/PiliPlus&type=Date" />
 </picture>
</a>
