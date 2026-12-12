import { randomBytes } from 'node:crypto';
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';

initializeApp();

const db = getFirestore();
const auth = getAuth();
const users = db.collection('Users');

async function requireHod(uid: string | undefined): Promise<void> {
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Please sign in first.');
  }

  const snapshot = await users.doc(uid).get();
  const profile = snapshot.data();
  if (!snapshot.exists || profile?.role !== 'hod' || (profile.status ?? 'active') !== 'active') {
    throw new HttpsError('permission-denied', 'Only an active HOD can manage teacher accounts.');
  }
}

function requiredString(value: unknown, field: string, maxLength: number): string {
  if (typeof value !== 'string' || value.trim().length === 0 || value.trim().length > maxLength) {
    throw new HttpsError('invalid-argument', `A valid ${field} is required.`);
  }
  return value.trim();
}

export const createTeacherAccount = onCall(async (request) => {
  await requireHod(request.auth?.uid);

  const name = requiredString(request.data?.name, 'name', 100);
  const email = requiredString(request.data?.email, 'email', 254).toLowerCase();
  const department = requiredString(request.data?.department, 'department', 100);
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpsError('invalid-argument', 'Enter a valid teacher email address.');
  }

  // The HOD does not choose or know the teacher's permanent password. A random
  // temporary credential is generated; the teacher uses Forgot Password to
  // set a private password via Firebase Authentication.
  const temporaryPassword = randomBytes(36).toString('base64url');
  let createdUid: string | undefined;

  try {
    const createdUser = await auth.createUser({
      email,
      password: temporaryPassword,
      displayName: name,
      disabled: false,
    });
    createdUid = createdUser.uid;

    await users.doc(createdUid).set({
      uid: createdUid,
      name,
      email,
      department,
      role: 'teacher',
      status: 'active',
      createdAt: FieldValue.serverTimestamp(),
      createdBy: request.auth?.uid,
    });

    return { uid: createdUid };
  } catch (error) {
    if (createdUid) {
      try {
        await auth.deleteUser(createdUid);
      } catch (_) {
        // Preserve the original provisioning error.
      }
    }
    if (error instanceof HttpsError) throw error;
    const code = (error as { code?: string })?.code ?? '';
    const message = error instanceof Error ? error.message : 'Could not create the teacher account.';
    if (code === 'auth/email-already-exists' || message.toLowerCase().includes('already exists')) {
      throw new HttpsError('already-exists', 'An account with this email already exists.');
    }
    throw new HttpsError('internal', 'Teacher account could not be created. Check the email and try again.');
  }
});

export const setTeacherAccountStatus = onCall(async (request) => {
  await requireHod(request.auth?.uid);

  const uid = requiredString(request.data?.uid, 'teacher UID', 128);
  const disabled = request.data?.disabled;
  if (typeof disabled !== 'boolean') {
    throw new HttpsError('invalid-argument', 'The disabled value must be true or false.');
  }

  const teacherRef = users.doc(uid);
  const teacherSnapshot = await teacherRef.get();
  if (!teacherSnapshot.exists || teacherSnapshot.data()?.role !== 'teacher') {
    throw new HttpsError('not-found', 'Teacher account was not found.');
  }

  try {
    const existingAuthUser = await auth.getUser(uid);
    await auth.updateUser(uid, { disabled });
    try {
      await teacherRef.update({
        status: disabled ? 'disabled' : 'active',
        updatedAt: FieldValue.serverTimestamp(),
        updatedBy: request.auth?.uid,
      });
    } catch (error) {
      // Keep Authentication and Firestore status in sync if the profile write fails.
      try {
        await auth.updateUser(uid, { disabled: existingAuthUser.disabled });
      } catch (_) {
        // Preserve the original profile update failure.
      }
      throw error;
    }
    return { uid, disabled };
  } catch (_) {
    throw new HttpsError('internal', 'Teacher account status could not be updated.');
  }
});
