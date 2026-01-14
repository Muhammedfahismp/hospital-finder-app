const functions = require('firebase-functions');
const admin = require('firebase-admin');

try {
  admin.initializeApp();
} catch (e) {
  // ignore if already initialized
}

// Callable Function: Book appointment with double-booking prevention
exports.bookAppointment = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Sign in required');
  }

  const { hospitalId, doctorId, slot } = data || {};
  if (!hospitalId || !doctorId || !slot) {
    throw new functions.https.HttpsError('invalid-argument', 'hospitalId, doctorId, and slot are required');
  }

  const slotDate = new Date(slot);
  if (isNaN(slotDate.getTime())) {
    throw new functions.https.HttpsError('invalid-argument', 'slot must be an ISO date string');
  }

  const db = admin.firestore();
  const slotTs = admin.firestore.Timestamp.fromDate(slotDate);

  return await db.runTransaction(async (tx) => {
    // Query by doctorId only to avoid composite index requirement, then check slot in memory
    const apptQuery = db.collection('appointments')
      .where('doctorId', '==', doctorId)
      .limit(100);
    const existingSnap = await tx.get(apptQuery);
    let conflict = false;
    existingSnap.forEach((doc) => {
      const s = doc.get('slot');
      if (s && typeof s.toMillis === 'function') {
        if (s.toMillis() === slotTs.toMillis()) conflict = true;
      }
    });
    if (conflict) {
      throw new functions.https.HttpsError('already-exists', 'This time slot is already booked');
    }

    const docRef = db.collection('appointments').doc();
    tx.set(docRef, {
      userId: context.auth.uid,
      hospitalId,
      doctorId,
      slot: slotTs,
      status: 'booked',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { id: docRef.id, status: 'booked' };
  });
});

// Callable Function: Set custom role claims (requires caller to be system_admin)
exports.setUserRole = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Sign in required');
  }
  const callerClaims = context.auth.token || {};
  if (callerClaims.role !== 'system_admin') {
    throw new functions.https.HttpsError('permission-denied', 'Only system admins can set roles');
  }

  const { uid, role } = data || {};
  if (!uid || !role) {
    throw new functions.https.HttpsError('invalid-argument', 'uid and role are required');
  }

  await admin.auth().setCustomUserClaims(uid, { role });
  return { ok: true };
});

// Callable Function: Toggle or set Firestore isAdmin flag (secure)
// Requires caller to have admin claims: role == 'hospital_admin' or hospital_admin == true
exports.toggleUserAdmin = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Sign in required');
  }

  const callerClaims = context.auth.token || {};
  const isCallerAdmin = callerClaims.role === 'hospital_admin' || callerClaims.hospital_admin === true;
  if (!isCallerAdmin) {
    throw new functions.https.HttpsError('permission-denied', 'Admin privileges required');
  }

  const { targetUid, isAdmin } = data || {};
  if (!targetUid || typeof isAdmin !== 'boolean') {
    throw new functions.https.HttpsError('invalid-argument', 'targetUid and boolean isAdmin are required');
  }

  const db = admin.firestore();

  // Update Firestore mirror
  await db.collection('users').doc(targetUid).set({
    isAdmin,
    adminSince: isAdmin ? admin.firestore.FieldValue.serverTimestamp() : undefined,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    madeAdminBy: context.auth.uid,
  }, { merge: true });

  // Optionally mirror to custom claims for the target user
  // Note: This overwrites existing claims; consider merging in a production setup
  const existingClaims = (await admin.auth().getUser(targetUid)).customClaims || {};
  const newClaims = Object.assign({}, existingClaims, {
    hospital_admin: isAdmin,
    role: isAdmin ? 'hospital_admin' : existingClaims.role === 'hospital_admin' ? null : existingClaims.role,
  });
  await admin.auth().setCustomUserClaims(targetUid, newClaims);

  // Log admin action
  await db.collection('admin_logs').add({
    action: isAdmin ? 'make_admin' : 'remove_admin',
    userId: targetUid,
    details: isAdmin ? 'Granted admin via callable' : 'Removed admin via callable',
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
    madeBy: context.auth.uid,
  });

  return { ok: true, targetUid, isAdmin };
});