# API quick reference

- `POST /api/auth/register`, `POST /api/auth/login`, `GET /api/me`
- `GET /api/dashboard`
- `GET/POST /api/profiles`, `PUT /api/profiles/{id}`
- `GET/POST /api/documents` (multipart upload)
- `GET/POST /api/templates`
- `GET/POST /api/forms`
- `GET/POST /api/team` (admin only)
- `GET /api/billing/plans`
- `GET /api/audit` (admin only)

Pass `Authorization: Bearer <token>` and the active `X-Org-Id` header for workspace-scoped calls. Local development uses SQLite; production must use PostgreSQL and migrations.
