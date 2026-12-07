// Tests firestore.rules with the real rules engine (Firebase emulator).
// Run from this folder: npm ci && npm test
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getDoc, getDocs, setDoc, updateDoc,
} from 'firebase/firestore';

const KEY_A = 'a'.repeat(64); // sha256 hex of a name is 64 characters
const KEY_B = 'b'.repeat(64);
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-teachme',
    firestore: { rules: readFileSync('../../firestore.rules', 'utf8') },
  });
});
after(() => env.cleanup());
beforeEach(() => env.clearFirestore());

const as = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();
const profile = { name: 'Ana', isGuest: false, createdAt: new Date() };
const step = { lastStep: 2, completed: false, updatedAt: '2026-12-06T10:00:00' };

describe('users/{uid}', () => {
  test('owner can create, read, update and delete their profile', async () => {
    const db = as('ana');
    await assertSucceeds(setDoc(doc(db, 'users/ana'), profile));
    await assertSucceeds(getDoc(doc(db, 'users/ana')));
    await assertSucceeds(updateDoc(doc(db, 'users/ana'), { name: 'Anita' }));
    await assertSucceeds(deleteDoc(doc(db, 'users/ana')));
  });

  test('guests (empty name) are allowed', async () => {
    await assertSucceeds(setDoc(doc(as('g1'), 'users/g1'),
      { name: '', isGuest: true, createdAt: new Date() }));
  });

  test('nobody else can read or write it', async () => {
    await assertSucceeds(setDoc(doc(as('ana'), 'users/ana'), profile));
    await assertFails(getDoc(doc(as('mallory'), 'users/ana')));
    await assertFails(setDoc(doc(as('mallory'), 'users/ana'), profile));
    await assertFails(deleteDoc(doc(as('mallory'), 'users/ana')));
    await assertFails(getDoc(doc(anon(), 'users/ana')));
  });

  test('profile shape is enforced', async () => {
    const db = as('ana');
    await assertFails(setDoc(doc(db, 'users/ana'), { ...profile, isAdmin: true }));
    await assertFails(setDoc(doc(db, 'users/ana'), { ...profile, name: 'A'.repeat(41) }));
    await assertFails(setDoc(doc(db, 'users/ana'), { ...profile, name: 42 }));
    await assertFails(setDoc(doc(db, 'users/ana'), { ...profile, isGuest: 'no' }));
  });
});

describe('users/{uid}/progress/{lesson}', () => {
  test('owner can save, read and reset progress', async () => {
    const db = as('ana');
    await assertSucceeds(setDoc(doc(db, 'users/ana/progress/tawag'), step));
    await assertSucceeds(setDoc(doc(db, 'users/ana/progress/tawag'),
      { ...step, completed: true, practiceScore: 5, practiceTotal: 7 }));
    await assertSucceeds(getDocs(collection(db, 'users/ana/progress')));
    await assertSucceeds(deleteDoc(doc(db, 'users/ana/progress/tawag')));
  });

  test('nobody else can read or change it', async () => {
    await assertSucceeds(setDoc(doc(as('ana'), 'users/ana/progress/tawag'), step));
    await assertFails(getDocs(collection(as('mallory'), 'users/ana/progress')));
    await assertFails(setDoc(doc(as('mallory'), 'users/ana/progress/tawag'),
      { ...step, completed: true }));
  });

  test('only real lessons and the expected fields', async () => {
    const db = as('ana');
    await assertFails(setDoc(doc(db, 'users/ana/progress/not_a_lesson'), step));
    await assertFails(setDoc(doc(db, 'users/ana/progress/tawag'), { ...step, isAdmin: true }));
    await assertFails(setDoc(doc(db, 'users/ana/progress/tawag'), { ...step, lastStep: -1 }));
    await assertFails(setDoc(doc(db, 'users/ana/progress/tawag'), { ...step, lastStep: '2' }));
    await assertFails(setDoc(doc(db, 'users/ana/progress/tawag'), { ...step, completed: 1 }));
    await assertFails(setDoc(doc(db, 'users/ana/progress/tawag'),
      { ...step, practiceScore: 999, practiceTotal: 7 }));
    await assertFails(setDoc(doc(db, 'users/ana/progress/tawag'),
      { ...step, practiceScore: 3, practiceTotal: 0 }));
  });
});

describe('usernames/{key}', () => {
  const entry = (uid) => ({ uid, email: `u${uid}@users.teachme.invalid` });

  test('a signed-in user can claim a free name for themselves', async () => {
    await assertSucceeds(setDoc(doc(as('ana'), `usernames/${KEY_A}`), entry('ana')));
  });

  test('anyone can look up one name, but not list them', async () => {
    await assertSucceeds(setDoc(doc(as('ana'), `usernames/${KEY_A}`), entry('ana')));
    await assertSucceeds(getDoc(doc(anon(), `usernames/${KEY_A}`)));
    await assertFails(getDocs(collection(anon(), 'usernames')));
    await assertFails(getDocs(collection(as('ana'), 'usernames')));
  });

  test('a name cannot be taken over, claimed for someone else, or deleted by others', async () => {
    await assertSucceeds(setDoc(doc(as('ana'), `usernames/${KEY_A}`), entry('ana')));
    await assertFails(setDoc(doc(as('mallory'), `usernames/${KEY_A}`), entry('mallory')));
    await assertFails(setDoc(doc(as('mallory'), `usernames/${KEY_B}`), entry('ana')));
    await assertFails(deleteDoc(doc(as('mallory'), `usernames/${KEY_A}`)));
    await assertSucceeds(deleteDoc(doc(as('ana'), `usernames/${KEY_A}`)));
  });

  test('signed-out visitors cannot claim names; keys must be hashes', async () => {
    await assertFails(setDoc(doc(anon(), `usernames/${KEY_A}`), entry('x')));
    await assertFails(setDoc(doc(as('ana'), 'usernames/ana'), entry('ana')));
    await assertFails(setDoc(doc(as('ana'), `usernames/${KEY_A}`),
      { ...entry('ana'), extra: 1 }));
  });
});

test('everything else is closed', async () => {
  await assertFails(setDoc(doc(as('ana'), 'admin/config'), { open: true }));
  await assertFails(getDoc(doc(as('ana'), 'admin/config')));
});
