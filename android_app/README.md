# SVR SmartFill AI — Android App v2.0.0 (Flutter / Material 3)

Professional, bilingual (English + हिन्दी), dynamic Android application implementing all modules from **SVR SmartFill AI V5 Complete Guide**.

## Brand Logo & Design
- Official rounded shield-document + AI-spark logo (`assets/images/svr_logo.png`) + Android adaptive launcher icons (`mipmap-mdpi` .. `xxxhdpi` + `mipmap-anydpi-v26`).
- Midnight Navy (`#0E172B`) + Electric Lime (`#B8F36A`) + Royal Blue (`#2563EB`) palette with animated **Light / Dark theme**.

## Activated V5 Modules (per PDF Guide)
1. **User Roles & RBAC (Sec 3)**: 5 roles (`Owner`, `Company Admin`, `HR / Supervisor`, `Staff`, `Individual User`) with permissions matrix & demo role switcher.
2. **AI Document Scanner / OCR (4.1)**: Real file picker (`PDF`, `JPG`, `PNG`, `WEBP`), auto document-type suggestion (`Aadhaar`, `PAN`, `Voter ID`, `Passport`, `Marksheet`, `Joining Document`, `Labour Card`), confidence score, blur/duplicate/expiry/DOB conflict warnings, and edit → approve → save to profile.
3. **Smart Auto Form Filler (4.2)**: Maps profile data → template fields (`text`, `tel`, `email`, `date`, `number`, `textarea`, `select`/dropdown, `checkbox`) with preview of mapped vs. unmapped fields before saving.
4. **Company & Labour Forms (4.3)**: Pre-seeded templates covering Employee Joining & Biodata (with Nominee & Emergency Contact), Labour Registration, Attendance Log, Leave Application, Advance/Salary Request, and Vendor KYC Intake.
5. **Document Management (4.4)**: List & Employee-Folder views, missing document checklist, duplicate alerts, expiry reminders, and clipboard export.
6. **AI Error Detection (4.5)**: Automatic required-field, date-format, phone/email, blur/low-confidence, duplicate filename, expiry, and cross-document DOB/name conflict validators.
7. **Template Builder (4.6)**: Department tagging, dropdown options, checkbox declarations, required rules, and template versioning (`v1`, `v2`...).
8. **Voice Assistant (4.7)**: Hindi (`hi-IN`) & English (`en-IN`) command parser with action preview cards & mandatory confirmation dialogs for sensitive actions (export/delete).
9. **Admin Dashboard & Reports (4.8)**: Live KPI counts, AI alert strip, audit activity timeline, and role-gated CSV report export.
10. **Cloud Sync, Offline Queue & Backup (4.9)**: Simulated offline mode toggle, offline work queue, Sync Now flush, side-by-side conflict resolver (`Keep Local` / `Keep Server`), and JSON backup export/restore.
11. **WhatsApp Business Intake (4.10)**: Consent-verified intake queue for official WhatsApp Business API (no scraping/unofficial automation).
12. **Plans & Billing (4.11)**: `Free Trial`, `Basic`, `Professional`, and `Business` catalogue with live usage meters. *(Payment webhooks not connected.)*

## Build APK
```bash
cd android_app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
For a smaller APK (~20 MB for modern 64-bit phones):
```bash
flutter build apk --release --target-platform android-arm64
```
