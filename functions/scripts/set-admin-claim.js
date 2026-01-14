// One-off script to set `hospital_admin: true` custom claim for a user UID
// Usage:
//   1) Place service account JSON at: functions/serviceAccountKey.json
//   2) Run: cd functions && npm i && node scripts/set-admin-claim.js <UID>
//      - Example: node scripts/set-admin-claim.js ugKsnu3tyGfKIdbn8BjTSIzweIM2
//   3) Optional: set env FIREBASE_PROJECT_ID if needed (defaults to hospital-finding-b97ec)

const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

async function main() {
  const uid = process.argv[2] || 'ugKsnu3tyGfKIdbn8BjTSIzweIM2';
  const projectId = process.env.FIREBASE_PROJECT_ID || 'hospital-finding-b97ec';
  const keyPath = process.env.GOOGLE_APPLICATION_CREDENTIALS || path.join(__dirname, '..', 'serviceAccountKey.json');

  if (!fs.existsSync(keyPath)) {
    console.error('Service account key not found at:', keyPath);
    console.error('Place your JSON key at functions/serviceAccountKey.json or set GOOGLE_APPLICATION_CREDENTIALS.');
    process.exit(1);
  }

  const serviceAccount = require(keyPath);

  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    projectId,
  });

  try {
    const user = await admin.auth().getUser(uid);
    const existing = user.customClaims || {};
    const updated = { ...existing, hospital_admin: true };
    await admin.auth().setCustomUserClaims(uid, updated);
    console.log('Success: set custom claims for UID', uid, '=>', updated);
    console.log('Note: user must sign out and sign back in to refresh token.');
  } catch (err) {
    console.error('Failed to set claims:', err && err.message ? err.message : err);
    process.exit(1);
  }
}

main();