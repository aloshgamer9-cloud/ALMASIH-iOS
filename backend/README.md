# ALMASIH Store: invitation-only membership

This Worker file combines the existing ALMASIH health and speed-test routes with the store API. Do not deploy until the Cloudflare resources and secrets below have been created and bound to the production Worker.

## Membership rules
- A developer-created invitation code can be redeemed once.
- Each successful redemption creates a random bearer session stored only as a SHA-256 hash in D1.
- Membership expires 30 days after redemption.
- Catalog access and IPA downloads require a valid, unexpired, non-revoked member token.
- Invitation codes expire after 30 days if unused.
- Admin operations require STORE_ADMIN_TOKEN or the owner-only STORE_OWNER_TOKEN secret. Never put either secret in the iOS app or source control.
- The developer enters STORE_OWNER_TOKEN once in the app; the verified key is stored in iOS Keychain and grants owner access without a 30-day membership. Rotating the Cloudflare secret requires re-entering the new key.
- The current client keeps the member token in iOS Keychain. This first version is an invite-bound device session, not an email/password account or cross-device recovery system.

## Cloudflare resources
Create these resources in the same Cloudflare account:
1. KV namespace for app catalog; bind as STORE_APPS.
2. R2 bucket named almasih-store-files; bind as STORE_FILES.
3. D1 database named almasih-store-db; bind as STORE_DB.
4. Worker secret STORE_ADMIN_TOKEN with a long random value (optional separate admin access).
5. Worker secret STORE_OWNER_TOKEN with a separate cryptographically random value of at least 32 characters. Keep it private; enter it only in the developer-access field in the app.

Update the placeholder KV and D1 IDs in wrangler.toml with the real IDs. Apply the SQL migration:
```sh
wrangler d1 execute almasih-store-db --remote --file=./migrations/0001_store_membership.sql
```
Then deploy from this directory:
```sh
wrangler deploy
```

For an existing dashboard-managed Worker, add the D1/KV/R2 bindings and secret to that same Worker before replacing its source with worker.js. The file includes the original /health, /speed/download and /speed/upload routes. Verify all three after deployment.

## Routes
- POST /store/auth/owner — owner bearer key; verifies the owner key for the app and grants owner-level catalog, IPA-download, and admin access without expiry.
- POST /store/auth/redeem — JSON { "code": "ALM-..." }; consumes a single-use invite and returns a 30-day member token.
- GET /store/apps — member bearer token required.
- GET /store/file/{id}/icon — public icon asset; GET /store/file/{id}/ipa — active member bearer token required.
- POST /store/admin/invites — admin bearer token, JSON { "count": 1..50 }; returns codes once.
- GET /store/admin/members — admin bearer token; lists recent memberships for the developer panel.
- POST /store/admin/apps — admin bearer token, multipart IPA and icon upload.
- DELETE /store/admin/apps/{id} — admin-only unpublish and delete stored objects.
- POST /store/admin/members/{id}/revoke — admin-only membership revocation.

Invitation codes are returned only at creation time; store them securely. If a member loses their Keychain session, revoke that membership and issue a new invite. iOS cannot silently install an IPA: a compatible signing and distribution flow is still required.
