# ALMASIH iOS

ALMASIH is an Arabic-first SwiftUI iOS app with a public app catalog, owner tools, device diagnostics, network utilities, and a black/dark-gold interface.

## iOS project

- Open the generated Xcode project from `project.yml` using XcodeGen.
- Minimum deployment target: iOS 16.
- Arabic is the default language; English is available in Settings.
- Main tabs: Home, Store, Monitor, Tools, Settings.

## Cloudflare Worker

The Worker source is in `backend/src/index.js`. Configure the D1 binding named `DB` using `backend/wrangler.toml`.

### D1 schema

A first-install schema migration is provided in `backend/migrations/0001_init.sql`. It creates the app catalog, subscription codes, and redemption tables if they do not already exist.

From the `backend` directory, apply it only when the database needs initialization:

```sh
npx wrangler d1 migrations apply almasih-db --remote
```

Do not apply migrations to a live database until its existing tables and data have been checked and backed up.

### Required Worker secrets

- `STORE_OWNER_TOKEN`: a long random owner password/token (at least 24 characters).
- `GITHUB_TOKEN`: a GitHub fine-grained personal access token restricted to this repository, with repository Contents permission set to Read and write. The Worker uses it server-side to create Releases and upload IPA assets. Never put this token in the iOS app, source files, or a public message.

Set both as Cloudflare Worker secrets for the Production environment. The app's direct IPA upload endpoint requires `GITHUB_TOKEN`; without it, upload returns HTTP 503. Existing HTTPS-hosted IPA links can still be registered without direct file upload.

### IPA upload limits and storage

- Direct IPA upload currently accepts files up to 40 MiB.
- The Worker accepts the multipart upload, buffers the file for the GitHub API request, and stores it as a GitHub Release asset.
- This uses GitHub's available repository/release capacity and policies; it is not unlimited storage. Keep the repository public only if public downloads are intended.
- No Cloudflare R2 bucket or paid storage service is configured.

### Routes

- `GET /health`: Worker health.
- `GET /apps`: public app catalog.
- `GET /owner/apps`: owner app list.
- `POST /owner/apps`: add app metadata using an HTTPS IPA URL.
- `PUT /owner/apps/:id`: update app metadata.
- `DELETE /owner/apps/:id`: remove app metadata.
- `POST /owner/upload-ipa`: upload an IPA as a GitHub Release asset.
- `POST /owner/invites`: create a single-use invite code.
- `GET /owner/subscriptions`: list invite codes and activation status.
- `POST /subscribe/redeem`: redeem an invite code for a device.

Owner routes require the `Authorization: Bearer <STORE_OWNER_TOKEN>` header.

## Build and verification

The GitHub Actions workflow runs UI tests and build jobs only for pushes to `main` or manual workflow dispatch. Feature branches do not trigger that workflow under the current configuration. Build and test results must be checked before describing an IPA as ready to install.
