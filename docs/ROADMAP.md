# V5 feature implementation map

| Feature requested | Included in this foundation | Production dependency / remaining work |
|---|---|---|
| AI document intelligence | Upload, PDF text extraction, OCR hook, review state | Configure Tesseract eng+hin; add provider-backed classification/field extraction with consent and retention controls |
| Smart autofill | Chrome extension fills standard HTML controls after user click | Improve field mapping, custom widgets, date/dropdown validation and per-site permission UI |
| Company & labour module | Category-based templates and form records | Add dedicated employee lifecycle, nominee, emergency, attendance, leave and approval workflows |
| Document management | Upload metadata, OCR text and listing | Encrypted object storage, folders, retention, malware scan, deletion/export and missing-document rules |
| Hindi/English voice | Browser speech recognition UI | Native Windows dictation and accessibility testing; browser support varies |
| Admin dashboard | Dashboard counters, team roles and audit log | Advanced reports, usage charts, export and role policy matrix |
| AI error detection | Review queue and manual validation boundary | Add deterministic validators and optional AI suggestions; never silently overwrite source values |
| Template builder | User-defined fields and categories | Drag/drop builder, conditional logic, PDF layouts and versioning |
| Cloud + offline | Local dev DB and browser-local extension profile | Production encrypted sync, conflict resolution, offline queue and managed backup |
| WhatsApp import | Extension / document upload entry points | Official WhatsApp Business Cloud API, verified webhook, consent and provider approval |
| Auto update | Versioned repository foundation | Signed Windows installer and Chrome Web Store publishing/update channel |
| Multi-user | Organizations, membership roles and JWT | Email invitations, MFA, session revocation, granular permissions and tenant-isolation tests |
| SaaS billing | Plan catalogue and plan metadata | Razorpay/Stripe integration, verified webhooks, GST invoices, refunds and entitlement enforcement |
| Translation | Hindi/English interface toggle and bilingual labels | Full content translation and reviewed terminology dictionary |
| Digital signing | Manual review workflow only | Integrate a legally compliant e-sign provider; no simulated signature or automatic declaration |

## Security requirements
- Enforce tenant scoping in every data query; add automated cross-tenant tests before production.
- Use HTTPS, secure cookies or short-lived tokens with refresh rotation, MFA and rate limiting.
- Encrypt sensitive fields and object storage; use a secrets manager and key rotation.
- Mask Aadhaar and other identifiers; collect only required data and define deletion/retention windows.
- Do not bypass OTP, CAPTCHA, access controls, payments or legal declarations.
