# ALMASIH Store backend integration

This folder contains the owner-only store upload API starter. It is not yet deployed.

## Required bindings and secret
- KV namespace binding: STORE_APPS
- R2 bucket binding: STORE_FILES (bucket name: almasih-store-files)
- Worker secret: STORE_ADMIN_TOKEN

## Important deployment safeguard
The existing production Worker at almasih-ios.aloshgamer9.workers.dev also serves the app's network and speed-test endpoints. Do not deploy this starter by itself: doing so would replace those existing routes. First merge the routes from the currently deployed Worker source into worker.js, then deploy and test all old and new endpoints together. The current source is not present in this repository, so deployment is intentionally not automated.

## API
- GET /store/apps — public list of published apps
- POST /store/admin/apps — owner-only multipart upload with name, description, version, category, ipa, and icon
- GET /store/file/{id}/ipa — download uploaded IPA
- GET /store/file/{id}/icon — app icon

iOS installation is not automatic: uploaded IPAs still need a supported signing and distribution process. Broadcast push notifications require APNs setup and are a later stage; this starter does not send them.
