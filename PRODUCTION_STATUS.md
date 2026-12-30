# Build status — V5 SaaS foundation

## Runnable now
- Account registration and login with JWT
- Organization workspace creation and owner role
- Workspace-scoped profiles, documents, templates and form records
- Team listing and member addition for existing accounts
- Dashboard counters and audit events
- Plan catalogue (metadata only)
- PDF text extraction and Tesseract OCR hook
- Chrome extension manual fill for standard HTML inputs/selects/textareas
- Browser speech-to-text UI when supported
- Windows start script for local development

## Not yet production-complete
- AI document classification and reliable structured extraction
- End-to-end dedicated company/labour workflows and approvals
- Encrypted document storage, retention controls and malware scanning
- Robust offline sync and conflict resolution
- WhatsApp Business API integration
- Payment gateway, webhook verification, invoices and entitlement enforcement
- Signed Windows installer and automatic updater
- MFA, refresh-token rotation, email invitations, password reset and rate limiting
- Full tenant-isolation, security and performance test suite

Do not onboard real customers or upload sensitive identity documents until the production items are implemented and independently tested. The current local database stores extracted document text and uploaded files on the API host; it is a development foundation.
