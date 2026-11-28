# Changelog

## [Unreleased]

### Fixed
- The update dialog shows release notes as clean headings and bullets instead of raw markdown symbols (1081b58)

## [1.4.0] — 2026-11-28

### Added
- In-app updates: when a newer release is on GitHub, the app offers it on launch with its release notes. Tap Update and it downloads the new version and opens Android's installer; one tap on Install finishes the job, and your sign-in and data stay. The first time, Android asks you to allow ClasSync to install apps (7a7a96b, 4acc49d)

[1.4.0]: https://github.com/mahtamun-hoque-fahim/clasSync/compare/v1.3.0...v1.4.0

## [1.3.0] — 2026-11-28

### Added
- Exam routine: in exam mode the home screen lists every exam in date order ("In 19 days", "Tomorrow", "Today", "Done"), the next one in your accent colour, instead of the class timetable (79edbf3)
- Web portal built for big screens: one centered column with the Now card on top and the routine right below it; the week grid stretches to fill the screen and highlights today (1f8e014, eb10a54)
- New sign-in page: dark brand panel with the grad-cap icon beside a sign-in card, and a single column on phones (cf2f64d, 4d0073a)
- The browser tab icon follows your accent colour, like the phone's launcher icon (33a520b)

### Changed
- New typeface: Google Sans, with Hind Siliguri for Bengali text (d80b136)
- Settings sit in a readable centered column on wide screens (6bf34a0)
- The Now card's text stops growing on wide screens (dd423bf)
- Home-screen widget lines sit 4% further apart (9d2d435)

### Fixed
- Web updates show up on a normal reload; the site no longer serves an hour-old copy after a deploy (2cdefe9)

[1.3.0]: https://github.com/mahtamun-hoque-fahim/clasSync/compare/v1.2.0...v1.3.0

## [1.2.0] — 2026-11-17

### Added
- Due countdown on the card's third line: names the course/kind and time left ("Math-3: 2d left", "Math-3: 6h left") — hours count down inside the item's day when a course is chosen, never below "1d left" otherwise (b02a170)
- Multiple coursework aggregates into "{n} tasks, {closest course}: {time left}" on both the app Now card and home-screen widget (b02a170)
- Ct.course is now optional — old JSON without a course still parses (b02a170)

### Changed
- Widget type dial: all texts 4% smaller, line height 2% less (311792b)
- Card title shows "Untitled" fallback when a course is missing (2bcebd6)
- Widget spacer uses a TextView so MIUI's inflater doesn't reject it (81d0bed)
- Headline runs over the accent panel with a sharp white shadow (493581e)

[1.2.0]: https://github.com/mahtamun-hoque-fahim/clasSync/compare/v1.1.0...v1.2.0

[1.1.0]: https://github.com/mahtamun-hoque-fahim/clasSync/compare/v1.0.0...v1.1.0
