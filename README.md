# FLIXORA iOS

A separate native iPhone application for the FLIXORA ecosystem.

## Platform rules
- Native iOS implementation using **Swift** and **SwiftUI**.
- No Flutter and no Android APK reuse.
- Android source repository is reference-only and must not be modified.
- iPhone-native safe areas, navigation, touch interactions, and adaptive layouts.
- FLIXORA visual identity: near-black surfaces, gold highlights, and the familiar FLIXORA content/player experience.

## Reference baseline
- Android repository: [shohanur2/FLIXORA-2.0](https://github.com/shohanur2/FLIXORA-2.0)
- Requested reference: **GitHub Actions Build #619**, successful run on `experiment/home-screen-ui`.
- Build #619 commit: `f0ec21210ad23cb0685302b45bc0b00bb9e09356`.
- Build #619 run: https://github.com/shohanur2/FLIXORA-2.0/actions/runs/48928672092

The Android project is read-only for this iOS work. Do not push, commit, or edit anything in that repository.

## Current iOS foundation
- Xcode project: `FLIXORA.xcodeproj`
- App entry: `FLIXORA/FLIXORAApp.swift`
- Minimum deployment target: iOS 16
- Bundle identifier: `com.flixora.ios`
- CI: GitHub Actions macOS simulator build

## Implementation status
The first commit establishes the native SwiftUI application shell and iPhone tab navigation. Screens currently provide visual scaffolding only. Provider data integration, saved/download persistence, subtitle handling, and AVPlayer playback must be implemented and tested as separate native iOS features before they are considered complete.
