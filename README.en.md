<p align="center">
  <img src="Assets/CalabelIcon.png" width="128" alt="Calabel icon">
</p>

# Calabel

[한국어](README.md) · **English**

**A small macOS app that shows the time until your next event in the menu bar.**

You can see your current or next event and how much time is left without opening a calendar app.

```
▍Design review… · in 1h 20m
```

Click the menu bar item to see events from today through the next six days. Click an event to open it in macOS Calendar.

## Features

- **Menu bar countdown**
  - An ongoing event shows as `30m left`, and an upcoming one as `in 2h`.
  - An ongoing event is shown before the next upcoming one.
  - All-day events never drive the countdown.
- **Seven-day agenda:** events from today through six days ahead, grouped by day. Clicking an event opens it in Calendar.
- **Hides itself:** if no event starts within your chosen window (default 12 hours, 1–168 hours), the menu bar item disappears. Open the app again while it is hidden to get to Settings.
- **Calendar color marker:** a bar in the event's calendar color next to the title. It can be turned off.
- **Korean / English:** follows the system language, or choose one in Settings.
- **Open at login:** on first launch, Calabel asks whether to add itself as a login item.

## Settings

| Setting | Default | Range |
|---|---|---|
| Calendars to show | — | Any calendar in macOS Calendar |
| Show calendar colors | On | On / Off |
| Text size | 12 pt | 10–18 pt |
| Maximum title length | 22 characters | 5–60 (one Korean syllable counts as one) |
| Show … after a shortened title | On | On / Off |
| Shorten title when the countdown gets longer | Off | On / Off |
| Marker spacing | 4 pt | 0–16 pt |
| Countdown style | Standard | Standard `in 1h 30m` / Timer `in 1:30` (Korean also offers `1h 30m`) |
| Hide title in the menu bar | Off | On / Off |
| Marker thickness | 3 pt | 1–8 pt |
| Show events within | 12 hours | 1–168 hours |

**"Shorten title when the countdown gets longer" keeps the menu bar item from growing.** When `in 2h` becomes `in 1h 59m`, the item gets wider. With this on, the title is shortened by the same amount. At least five title characters stay, so shorter titles are never cut.

**Countdown style** applies to the menu bar only; the agenda menu and tooltip keep the standard wording. In the timer style, upcoming events read `in 1:30` and ongoing ones `1:30 left`. Timer digits have equal widths, so the item does not move as time passes.

## Privacy

- Calendar data is read only on your Mac. There is no server, account, or network access.
- Events are read only: never created, changed, or deleted. Calabel sends no notifications.
- Calendar access is requested only when you click **Connect Calendar**. Just launching the app does not show the permission prompt.
- Settings are stored only in this Mac's user defaults (UserDefaults).

If you have connected iCloud or Google accounts to macOS Calendar, macOS handles that sync and Calabel only reads the result.

## Install and run

Requirements:
- macOS 14 or later
- Xcode Command Line Tools with Swift (`xcode-select --install`)

```sh
git clone https://github.com/leehan416/Calabel.git
cd Calabel
scripts/build-app.sh
open build/Calabel.app
```

1. In the Settings window, click **Connect Calendar** and allow calendar access.
2. Choose the calendars to show in the menu bar.

You can move `build/Calabel.app` to `/Applications`. The build is only ad-hoc signed for local use, so it is not suited to handing out to other Macs as is.

### Try it without your own events

```sh
build/Calabel.app/Contents/MacOS/Calabel --demo       # sample events, no calendar access needed
build/Calabel.app/Contents/MacOS/Calabel --settings   # open Settings on launch
```

## Development

```sh
scripts/test.sh        # logic tests: event choice, countdown text, title cutting, saved settings
scripts/check.sh       # debug build of the whole app
scripts/build-app.sh   # builds build/Calabel.app
```

No external packages: only Swift, AppKit, SwiftUI, and EventKit.

| Path | Contents |
|---|---|
| `Sources/Calabel/AgendaLogic.swift` | Choosing the event to show, grouping by day, cutting titles. Pure logic, testable without UI or EventKit |
| `Sources/Calabel/CalabelApp.swift` | Menu bar item and agenda menu |
| `Sources/Calabel/CalendarStore.swift` | EventKit reading and settings state |
| `Sources/Calabel/SettingsWindowController.swift` | Settings window |
| `Sources/Calabel/AppLanguage.swift` | Korean and English text |
| `Tests/CalabelTests` | Logic tests |
| `docs/` | Product scope, decisions, rules (in English) |

GitHub Actions runs the tests and builds the app on every push and pull request.

## License

[PolyForm Noncommercial 1.0.0](LICENSE) with an added permission for use at work.

- **Allowed:** personal use, use for work at a company, internal deployment within a company, changes, sharing for free
- **Not allowed:** selling Calabel or a changed version, charging for copies or access, including it in a paid product or service

Ask for separate permission if you want to sell it. The [LICENSE](LICENSE) file is the authoritative text.
