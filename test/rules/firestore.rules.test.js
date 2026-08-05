const fs = require('fs');
const path = require('path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  collection,
  doc,
  getDoc,
  setDoc,
  Timestamp,
  updateDoc,
} = require('firebase/firestore');

const rules = fs.readFileSync(
  path.join(__dirname, '..', '..', 'firestore.rules'),
  'utf8',
);

let testEnv;

describe('Firestore authorization foundation', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: 'attendance-system-rules-test',
      firestore: { rules },
    });
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  after(async () => {
    await testEnv.cleanup();
  });

  it('denies unauthenticated reads and writes', async () => {
    const db = testEnv.unauthenticatedContext().firestore();
    const target = doc(collection(db, 'unknownCollection'));

    await assertFails(getDoc(target));
    await assertFails(setDoc(target, { value: 'blocked' }));
  });

  it('denies a student changing their own role', async () => {
    await seedProfile('student-uid', 'student');
    const db = testEnv.authenticatedContext('student-uid').firestore();

    await assertFails(
      updateDoc(doc(db, 'users', 'student-uid'), { role: 'admin' }),
    );
  });

  it('denies a teacher changing their own role', async () => {
    await seedProfile('teacher-uid', 'teacher');
    const db = testEnv.authenticatedContext('teacher-uid').firestore();

    await assertFails(
      updateDoc(doc(db, 'users', 'teacher-uid'), { role: 'admin' }),
    );
  });

  it('limits students to their own active profile', async () => {
    await seedProfile('student-uid', 'student');
    await seedProfile('other-student-uid', 'student');
    const db = testEnv.authenticatedContext('student-uid').firestore();

    await assertSucceeds(getDoc(doc(db, 'users', 'student-uid')));
    await assertFails(getDoc(doc(db, 'users', 'other-student-uid')));
  });

  it('denies teachers access to admin-managed records', async () => {
    await seedProfile('teacher-uid', 'teacher');
    await seedProfile('admin-uid', 'admin');
    const db = testEnv.authenticatedContext('teacher-uid').firestore();

    await assertFails(getDoc(doc(db, 'branches', 'branch-1')));
    await assertFails(getDoc(doc(db, 'users', 'admin-uid')));
  });

  it('denies inactive users', async () => {
    await seedProfile('inactive-uid', 'student', false);
    const db = testEnv.authenticatedContext('inactive-uid').firestore();

    await assertSucceeds(getDoc(doc(db, 'users', 'inactive-uid')));
    await assertFails(getDoc(doc(db, 'branches', 'branch-1')));
  });

  it('allows an active admin only where admin access is explicit', async () => {
    await seedProfile('admin-uid', 'admin');
    const db = testEnv.authenticatedContext('admin-uid').firestore();

    await assertSucceeds(getDoc(doc(db, 'branches', 'branch-1')));
    await assertFails(getDoc(doc(db, 'attendanceSessions', 'session-1')));
  });

  it('denies student attendance writes and unknown collections', async () => {
    await seedProfile('student-uid', 'student');
    const db = testEnv.authenticatedContext('student-uid').firestore();

    await assertFails(
      setDoc(
        doc(db, 'attendanceSessions', 'session-1', 'entries', 'student-uid'),
        { status: 'present' },
      ),
    );
    await assertFails(getDoc(doc(db, 'not-in-the-schema', 'document-1')));
  });
});

async function seedProfile(uid, role, isActive = true) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const timestamp = Timestamp.fromDate(new Date('2026-01-01T00:00:00Z'));
    await setDoc(doc(db, 'users', uid), {
      role,
      profileId: `${role}-profile`,
      isActive,
      createdAt: timestamp,
      updatedAt: timestamp,
    });
  });
}
