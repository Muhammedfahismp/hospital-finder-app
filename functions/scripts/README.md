# Admin Claim Bootstrap

This folder contains a one-off script to set `hospital_admin: true` on a specific Firebase Auth user, used to grant access to the Admin UI.

## Prerequisites

- Service account JSON with `Editor` or `Firebase Admin` permissions for your project.
  - Download from Firebase Console → Project Settings → Service accounts → Generate new private key.
  - Save as `functions/serviceAccountKey.json`.
- Node.js installed.

## Usage

1. Open a terminal in the project root.
2. Run:
   - `cd functions`
   - `npm i`
   - `node scripts/set-admin-claim.js <ADMIN_UID>`
     - Example: `node scripts/set-admin-claim.js ugKsnu3tyGfKIdbn8BjTSIzweIM2`
3. Optional: set `FIREBASE_PROJECT_ID` env if needed (defaults to `hospital-finding-b97ec`).
4. Ask the admin user to sign out and sign back in to refresh their token.

## Notes

- The script merges existing custom claims, only adding `hospital_admin: true`.
- You can verify claims by checking Firebase Console → Authentication → Users → select user → User info → Custom claims (may require separate tooling).
- Remove the service account JSON from disk after use to reduce risk.