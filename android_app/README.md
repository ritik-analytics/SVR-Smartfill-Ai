# SVR SmartFill AI — Android App (Flutter / Material 3)

A professional, bilingual (English + हिन्दी), dynamic Android application built for **SVR SmartFill AI V5**.

## Features
- **Executive Overview Dashboard**: Animated completion ring, 2x2 animated KPI counters, review queue alert badge, quick-action carousel, and recent activity feed.
- **Documents & OCR Review**: Real Android file picker (`PDF`, `JPG`, `PNG`, `WEBP`) wired to `POST /api/documents`, editable OCR review sheet, automatic ID masking (`XXXX-XXXX-4821`), human verification workflow, and one-tap **Create Profile** from detected fields.
- **Dynamic Template-Driven Forms**: Select any template to dynamically render its exact input types (`text`, `date` picker, `tel`, `email`, `number`, `textarea`, `select`), plus one-tap **Auto-Fill from Profile** with smart fuzzy field matching and filled-field counter.
- **Profile Vault**: Searchable employee/applicant cards with completeness progress bar, masked Aadhaar/PAN enforcement, and dynamic custom key-value fields.
- **Template Builder**: Compose reusable templates (`company`, `labour`, `government`, `general`) with live field addition, type chips, required toggles, and removal.
- **Voice Assistant (HI / EN)**: Animated waveform equalizer, Hindi (`hi-IN`) & English (`en-IN`) toggle, editable transcript, copy to clipboard, and one-tap profile extraction. *(Offline preview included; wire Android `SpeechRecognizer` for live device STT.)*
- **Workspace Hub**: Team & Roles management, Subscription Plans (`Free`, `Starter ₹499/mo`, `Business ₹1,499/mo`, `Enterprise`), Audit Log timeline, API Server URL config with live ping test, Light/Dark theme switch, and English/हिन्दी toggle.

## Dual Mode
- **Interactive Demo Mode**: Launch immediately from the Sign-In screen without any backend server. All changes persist locally via `SharedPreferences`.
- **Live FastAPI Mode**: Point the app to your running `backend/` FastAPI server (`http://10.0.2.2:8000` on Android Emulator, or your LAN/HTTPS URL on a physical phone). Uses `Authorization: Bearer <token>` and `X-Org-Id` headers.

## Build APK
```bash
cd android_app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
Output APK: `build/app/outputs/flutter-apk/app-release.apk`

## Privacy & Safety Defaults
- Full Aadhaar numbers are never stored by default; sensitive ID values are automatically masked.
- AI/OCR output always starts in `needs_review` for mandatory human verification before official form use.
- Payment gateway is not connected in this V5 foundation (`billing/plans` is catalogue metadata).
- `usesCleartextTraffic="true"` is enabled for local HTTP development servers; switch to HTTPS and restrict cleartext traffic before production distribution.
