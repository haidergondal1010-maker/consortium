/**
 * Destructive Consortium data reset.
 *
 * Default mode is DRY RUN. Pass --execute to delete data.
 * Keeps only Firestore Users documents with role "teacher" or "hod",
 * and keeps only the corresponding Firebase Authentication accounts.
 *
 * Requires a trusted Firebase Admin service account. Never commit its JSON key.
 */
const admin = require("firebase-admin");

const execute = process.argv.includes("--execute");
const projectId = process.env.GCLOUD_PROJECT || process.env.FIREBASE_PROJECT_ID;

if (!projectId) {
  console.error("Set FIREBASE_PROJECT_ID (for example: consortium-4e3c6).");
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.applicationDefault(),
  projectId,
});

const db = admin.firestore();
const auth = admin.auth();

async function listAllAuthUsers() {
  const users = [];
  let pageToken;
  do {
    const page = await auth.listUsers(1000, pageToken);
    users.push(...page.users);
    pageToken = page.pageToken;
  } while (pageToken);
  return users;
}

async function listAllDocs(collectionRef) {
  const snapshot = await collectionRef.get();
  return snapshot.docs;
}

async function main() {
  console.log(`Project: ${projectId}`);
  console.log(`Mode: ${execute ? "LIVE DELETE" : "DRY RUN (no changes)"}`);

  const usersRef = db.collection("Users");
  const usersSnapshot = await usersRef.get();
  const preservedProfiles = usersSnapshot.docs.filter((doc) => {
    const role = String(doc.get("role") || "").toLowerCase();
    return role === "teacher" || role === "hod";
  });
  const preservedUids = new Set(preservedProfiles.map((doc) => doc.id));

  const authUsers = await listAllAuthUsers();
  const authUsersToDelete = authUsers.filter((user) => !preservedUids.has(user.uid));

  const topLevelCollections = await db.listCollections();
  const collectionsToDelete = topLevelCollections.filter(
    (collection) => collection.id !== "Users",
  );

  console.log("\nAccounts:");
  console.log(`  Teacher/HOD Firestore profiles to preserve: ${preservedProfiles.length}`);
  console.log(`  Firebase Auth accounts to preserve: ${authUsers.length - authUsersToDelete.length}`);
  console.log(`  Firebase Auth accounts to delete: ${authUsersToDelete.length}`);
  console.log(`  Other Users profiles to delete: ${usersSnapshot.size - preservedProfiles.length}`);

  console.log("\nFirestore collections to recursively delete:");
  for (const collection of collectionsToDelete) {
    const docs = await listAllDocs(collection);
    console.log(`  ${collection.id}: ${docs.length} top-level documents (including nested data)`);
  }

  if (!execute) {
    console.log("\nDry run complete. Review the project and counts above.");
    console.log("To perform the reset, rerun with: node reset.js --execute");
    return;
  }

  // Delete every top-level collection except Users, including nested subcollections.
  for (const collection of collectionsToDelete) {
    console.log(`Deleting Firestore collection: ${collection.id}`);
    await db.recursiveDelete(collection);
  }

  // Keep teacher/HOD profiles only. Recursive deletion also clears their nested subcollections.
  for (const doc of usersSnapshot.docs) {
    if (!preservedUids.has(doc.id)) {
      console.log(`Deleting user profile: ${doc.id}`);
      await db.recursiveDelete(doc.ref);
    } else {
      const subcollections = await doc.ref.listCollections();
      for (const subcollection of subcollections) {
        await db.recursiveDelete(subcollection);
      }
    }
  }

  // Remove all Auth accounts without a preserved teacher/HOD profile.
  for (let i = 0; i < authUsersToDelete.length; i += 100) {
    const batch = authUsersToDelete.slice(i, i + 100);
    const result = await auth.deleteUsers(batch.map((user) => user.uid));
    console.log(`Deleted Auth accounts: ${result.successCount}; failures: ${result.failureCount}`);
    if (result.errors.length) {
      for (const error of result.errors) {
        console.error(`  Auth deletion failed at index ${error.index}: ${error.error.message}`);
      }
    }
  }

  console.log("\nReset finished.");
  console.log(`Preserved teacher/HOD UIDs: ${[...preservedUids].join(", ") || "(none)"}`);
  console.log("Verify the preserved accounts in Firebase Authentication and Users before reopening the app.");
}

main().catch((error) => {
  console.error("\nReset failed:", error);
  process.exitCode = 1;
});
