# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

SwimCoachTimer is a native iOS app (SwiftUI, Swift 5, iOS 17.0+) for swimming coaches to time multiple swimmers across lanes during practice sessions. No external dependencies.

## Build & Run

```bash
# Build
xcodebuild -scheme SwimCoachTimer -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 16'

# Open in Xcode
open SwimCoachTimer.xcodeproj
```

No test target exists.

## Architecture

MVVM with SwiftUI. All source is under `SwimCoachTimer/`.

**Flow:** `SwimCoachTimerApp` → `ContentView` (NavigationStack) → `SettingsView` → `TimerView`

**Models/** — Data structures: `PracticeSettings` (circle time, lap count, wave interval, swimmer/course counts with row distribution algorithm), `LapRecord` (recorded lap times), `PendingMeasurement` (queued measurements).

**ViewModels/** — `TimerViewModel` (@MainActor) manages timer state, lap progression, time recording with wave correction, and undo. Published properties drive the UI reactively.

**Views/** — `SettingsView` persists config via @AppStorage with a history of up to 3 recent settings. `TimerView` shows circular progress, elapsed/remaining time, and recorded laps. `BubbleEffectView` provides animation feedback. `SelectAllTextField` wraps UITextField via UIViewRepresentable.

**Manegers/** (sic) — `VolumeButtonManager` uses KVO on AVAudioSession outputVolume to detect volume button presses and long-presses as input, resetting volume to midpoint to allow repeated presses.

## Key Design Decisions

- **Volume buttons as input:** The app monitors hardware volume buttons for hands-free time recording during coaching. Requires `audio` background mode in Info.plist.
- **Neumorphic UI:** Base color #E0E5EC with light/dark shadow pairs. Accent #489CC1.
- **Wave time correction:** Lap recordings are corrected based on wave intervals to account for staggered swimmer starts.
- **Row distribution:** `PracticeSettings.rowDistribution` smartly divides swimmers across available courses/lanes.
- **@MainActor:** Used on `TimerViewModel` and `VolumeButtonManager` for thread safety.
