# SVR SmartFill AI — V5 SaaS Foundation

A multi-tenant form automation platform foundation for Windows + Chrome + Web. It includes a FastAPI backend, browser extension, desktop launcher, bilingual dashboard, document/OCR pipeline hooks, template management, company/labour forms, voice input hooks, offline queue design, and subscription-ready tenant architecture.

> This is a runnable foundation, not a claim that every external integration is live. Production AI extraction, WhatsApp Business API, payment gateway, cloud object storage, email/SMS, and legally valid e-signing require provider credentials and security review. The app never bypasses OTP/CAPTCHA or submits legal declarations/payments automatically.

## Quick start (Windows 10/11)
1. Install Python 3.11+ and Node.js 20+.
2. Copy `.env.example` to `.env`; set a long `JWT_SECRET`.
3. Backend: `cd backend`, `py -m venv .venv`, `.venv\\Scripts\\activate`, `pip install -r requirements.txt`, `uvicorn app.main:app --reload`.
4. Open `http://127.0.0.1:8000/docs` for API docs and `web/index.html` for the dashboard (or serve `web` with `py -m http.server 5173`).
5. Chrome: open `chrome://extensions`, enable Developer mode, Load unpacked, select `extension`.
6. Desktop: `py desktop/launcher.py` (opens local dashboard in the default browser; optional pywebview can be added).

## Environment
See `.env.example`. SQLite is used for local development. Set `DATABASE_URL` to PostgreSQL for production. Do not commit `.env`, tokens, documents, database files, or encryption keys.

## Main modules
- Secure multi-tenant accounts, organization roles, JWT sessions
- Profile vault API and document metadata / local OCR extraction
- Template builder and safe form field mapping
- Company & labour form records
- Error/conflict checks and human review queue
- Voice input via browser speech recognition (browser support varies)
- Chrome extension autofill for standard HTML fields, with explicit user click
- Subscription plan and usage-meter foundation
- Offline queue / sync status foundation
- Admin overview and audit events

## Production checklist
- Deploy API behind HTTPS; use managed PostgreSQL, encrypted object storage and a secrets manager.
- Configure real payment provider and verify webhooks server-side before enabling paid access.
- Configure OCR language packs (Tesseract `eng` and `hin`) and test scans from actual devices.
- Add provider-backed AI extraction only after data-processing terms, retention and consent are approved.
- Run migrations, backups, penetration tests, rate limits, malware scanning and a privacy/legal review.
- Do not store full Aadhaar by default. Mask identifiers and collect only what is necessary.
