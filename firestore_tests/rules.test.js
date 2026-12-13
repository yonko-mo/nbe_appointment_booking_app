// Tests ../firestore.rules on the Firestore emulator: `npm test`.
//
// The emulator's clock cannot be set. Tests of fixed moments load the same
// rules with only the body of `now()` replaced. All others run the file as is.
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  collectionGroup,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  runTransaction,
  serverTimestamp,
  setDoc,
  setLogLevel,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

setLogLevel('silent'); // Every refusal would otherwise be printed.

const rules = readFileSync(
  new URL('../firestore.rules', import.meta.url),
  'utf8',
);

const BRANCH = 'cairo_moqattam';
const BRANCH_NAME = 'المقطم';
const SLOT_TIMES = Array.from({ length: 24 }, (_, i) => {
  const minutes = 9 * 60 + i * 15;
  const two = (n) => String(n).padStart(2, '0');
  return `${two(Math.floor(minutes / 60))}:${two(minutes % 60)}`;
});

// ---- Cairo dates, from Node's time zone database ------------------------

const cairoFormat = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'Africa/Cairo',
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
});
const cairoDate = (instant) => cairoFormat.format(instant);
const atMidnightUtc = (date) => new Date(`${date}T00:00:00Z`);
const addDays = (date, days) =>
  new Date(atMidnightUtc(date).getTime() + days * 86400000)
    .toISOString()
    .slice(0, 10);
const isWorkingDay = (date) => ![5, 6].includes(atMidnightUtc(date).getUTCDay());

/** The next [count] working days after [today]: what may be booked. */
function workingDaysAfter(today, count = 10) {
  const dates = [];
  for (let date = addDays(today, 1); dates.length < count; date = addDays(date, 1)) {
    if (isWorkingDay(date)) dates.push(date);
  }
  return dates;
}

// ---- Requests -----------------------------------------------------------

let serial = 0;
/** A valid National ID that no other request in this run has used. */
const newNationalId = () => `2950101${String(++serial).padStart(7, '0')}`;

/** What the app stores in a slot: 32 random hexadecimal characters. */
const newRef = () => randomBytes(16).toString('hex');

/** A booking, by default one that must be accepted on the real clock. */
function request({
  nationalId = newNationalId(),
  branchId = BRANCH,
  branchName = BRANCH_NAME,
  date = workingDaysAfter(cairoDate(new Date()))[1],
  time = '10:00',
  ref = newRef(),
} = {}) {
  const slotId = `${branchId}_${date}_${String(time).replace(':', '')}`;
  return {
    nationalId,
    slotId,
    slot: { branchId, date, time, ref },
    booking: {
      nationalId,
      branchId,
      branchName,
      date,
      time,
      createdAt: serverTimestamp(),
    },
    lock: { slotId, date },
  };
}

const paths = (r) => ({
  slot: `slots/${r.slotId}`,
  booking: `bookings/${r.slotId}`,
  lock: `nationalIds/${r.nationalId}`,
});

/** Writes the given parts of a booking together, without reading first. */
function commit(db, r, parts = ['slot', 'booking', 'lock']) {
  const batch = writeBatch(db);
  for (const part of parts) batch.set(doc(db, paths(r)[part]), r[part]);
  return batch.commit();
}

/**
 * What the app does: read the slot, then write all three. A slot that exists
 * already is ours only if it holds our reference.
 */
function book(db, r) {
  return runTransaction(db, async (transaction) => {
    const slot = await transaction.get(doc(db, paths(r).slot));
    if (slot.exists()) return slot.data().ref === r.slot.ref ? 'ours' : 'taken';
    for (const part of ['slot', 'booking', 'lock']) {
      transaction.set(doc(db, paths(r)[part]), r[part]);
    }
    return 'saved';
  });
}

// ---- Environment --------------------------------------------------------

async function environment(projectId, source = rules) {
  return initializeTestEnvironment({ projectId, firestore: { rules: source } });
}

/** The data at [path], read past the rules. Null when there is none. */
async function stored(env, path) {
  let data = null;
  await env.withSecurityRulesDisabled(async (context) => {
    data = (await getDoc(doc(context.firestore(), path))).data() ?? null;
  });
  return data;
}

async function count(env, name) {
  let size = 0;
  await env.withSecurityRulesDisabled(async (context) => {
    size = (await getDocs(collection(context.firestore(), name))).size;
  });
  return size;
}

/** Puts a booking in place as if it had been made earlier. */
async function seed(env, r) {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, paths(r).slot), r.slot);
    await setDoc(doc(db, paths(r).booking), {
      ...r.booking,
      createdAt: Timestamp.now(),
    });
    await setDoc(doc(db, paths(r).lock), r.lock);
  });
}

// ---- Tests on the real clock --------------------------------------------

describe('rules', () => {
  let env;
  let db;
  const newClient = () => env.unauthenticatedContext().firestore();

  before(async () => {
    env = await environment('demo-nbe');
    db = newClient();
  });
  beforeEach(() => env.clearFirestore());
  after(() => env.cleanup());

  describe('a booking', () => {
    test('saves all three documents', async () => {
      const r = request();
      assert.equal(await assertSucceeds(book(db, r)), 'saved');

      assert.deepEqual(await stored(env, paths(r).slot), r.slot);
      assert.deepEqual(await stored(env, paths(r).lock), r.lock);
      const booking = await stored(env, paths(r).booking);
      assert.equal(booking.nationalId, r.nationalId);
      assert.equal(booking.branchName, BRANCH_NAME);
      assert.ok(booking.createdAt instanceof Timestamp);
    });

    test('is accepted for every branch and all 24 times', async () => {
      const source = readFileSync(
        new URL('../lib/features/booking/data/static_branches.dart', import.meta.url),
        'utf8',
      );
      const branches = [...source.matchAll(/Branch\(id: '([^']+)', name: '([^']+)'\)/g)];
      assert.equal(branches.length, 14);

      for (const [, branchId, branchName] of branches) {
        await assertSucceeds(commit(db, request({ branchId, branchName })));
      }
      await env.clearFirestore();
      for (const time of SLOT_TIMES) {
        await assertSucceeds(commit(db, request({ time })));
      }
      assert.equal(await count(env, 'slots'), 24);
    });
  });

  describe('privacy', () => {
    test('anyone can read taken slots', async () => {
      const r = request();
      await commit(db, r);
      const other = newClient();
      await assertSucceeds(getDoc(doc(other, paths(r).slot)));
      const found = await assertSucceeds(
        getDocs(
          query(
            collection(other, 'slots'),
            where('branchId', '==', r.slot.branchId),
            where('date', '==', r.slot.date),
          ),
        ),
      );
      assert.deepEqual(found.docs.map((d) => d.data()), [r.slot]);
    });

    test('nobody can read bookings or National IDs', async () => {
      const r = request();
      await commit(db, r);
      for (const client of [db, newClient()]) {
        await assertFails(getDoc(doc(client, paths(r).booking)));
        await assertFails(getDoc(doc(client, paths(r).lock)));
        await assertFails(getDocs(collection(client, 'bookings')));
        await assertFails(getDocs(collection(client, 'nationalIds')));
        await assertFails(
          getDocs(
            query(
              collection(client, 'bookings'),
              where('nationalId', '==', r.nationalId),
            ),
          ),
        );
      }
      // Not even to learn that an ID has no lock.
      await assertFails(getDoc(doc(db, `nationalIds/${newNationalId()}`)));
    });
  });

  describe('privacy against indirect reads', () => {
    test('collection group queries are refused', async () => {
      await commit(db, request());
      await assertFails(getDocs(collectionGroup(db, 'bookings')));
      await assertFails(getDocs(collectionGroup(db, 'nationalIds')));
    });

    test('errors are the same whether a private document exists', async () => {
      const r = request();
      await commit(db, r);
      const base =
        `http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/demo-nbe` +
        '/databases/(default)/documents';
      const empty = { body: '{"fields":{}}' };
      const answers = async (name, id) => {
        const url = `${base}/${name}/${id}`;
        const attempts = [
          [url, { method: 'GET' }],
          [`${base}/${name}?documentId=${id}`, { method: 'POST', ...empty }],
          [`${url}?currentDocument.exists=true`, { method: 'PATCH', ...empty }],
          [`${url}?currentDocument.exists=false`, { method: 'PATCH', ...empty }],
          [`${url}?currentDocument.exists=true`, { method: 'DELETE' }],
        ];
        const statuses = [];
        for (const [target, init] of attempts) {
          statuses.push((await fetch(target, init)).status);
        }
        return statuses;
      };
      const refused = [403, 403, 403, 403, 403];
      assert.deepEqual(await answers('nationalIds', r.nationalId), refused);
      assert.deepEqual(await answers('nationalIds', newNationalId()), refused);
      assert.deepEqual(await answers('bookings', r.slotId), refused);
      assert.deepEqual(await answers('bookings', 'nothing'), refused);
    });
  });

  describe('several writes to one document in one commit', () => {
    /** All three documents of [r], then whatever [more] adds. */
    function batchOf(r, more) {
      const batch = writeBatch(db);
      for (const part of ['slot', 'booking', 'lock']) {
        batch.set(doc(db, paths(r)[part]), r[part]);
      }
      more(batch);
      return batch.commit();
    }

    test('cannot leave behind anything that was not checked', async () => {
      const r = request();
      const slot = doc(db, paths(r).slot);
      const booking = doc(db, paths(r).booking);
      const lock = doc(db, paths(r).lock);
      for (const more of [
        (b) => b.update(lock, { date: '2000-01-02' }),
        (b) => b.set(lock, { slotId: r.slotId, date: '2000-01-02' }),
        (b) => b.set(lock, { junk: 'x' }),
        (b) => b.update(booking, { date: '2099-01-01' }),
        (b) => b.update(booking, { nationalId: 'x' }),
        (b) => b.update(slot, { note: 'x' }),
        (b) => b.delete(slot),
        (b) => b.delete(booking),
        (b) => b.delete(lock),
      ]) {
        await assertFails(batchOf(r, more));
      }
      assert.equal(await count(env, 'slots'), 0);
      await assertSucceeds(batchOf(r, () => {}));
    });

    test('cannot replace an active lock', async () => {
      const r = request();
      const lock = doc(db, paths(r).lock);
      const held = {
        slotId: 'held',
        date: workingDaysAfter(cairoDate(new Date()))[4],
      };
      await env.withSecurityRulesDisabled(async (context) => {
        await setDoc(doc(context.firestore(), paths(r).lock), held);
      });
      for (const first of [
        (b) => b.set(lock, { slotId: r.slotId, date: '2000-01-02' }),
        (b) => b.update(lock, { date: '2000-01-02' }),
        (b) => b.delete(lock),
      ]) {
        const batch = writeBatch(db);
        first(batch);
        for (const part of ['slot', 'booking', 'lock']) {
          batch.set(doc(db, paths(r)[part]), r[part]);
        }
        await assertFails(batch.commit());
      }
      assert.deepEqual(await stored(env, paths(r).lock), held);
    });
  });

  describe('a taken slot', () => {
    test('cannot be booked again', async () => {
      const first = request();
      await assertSucceeds(book(db, first));
      const second = request();
      assert.equal(second.slotId, first.slotId);

      assert.equal(await book(newClient(), second), 'taken');
      await assertFails(commit(db, second));

      assert.equal((await stored(env, paths(first).booking)).nationalId, first.nationalId);
      assert.equal(await stored(env, paths(second).lock), null);
    });
  });

  describe('one upcoming booking per National ID', () => {
    test('a second one is refused and writes nothing', async () => {
      const first = request();
      await assertSucceeds(book(db, first));

      const dates = workingDaysAfter(cairoDate(new Date()));
      for (const change of [
        { time: '10:15' },
        { date: dates[9] },
        { date: dates[0] },
        { branchId: 'giza_dokki', branchName: 'الدقى' },
      ]) {
        const second = request({ nationalId: first.nationalId, ...change });
        await assertFails(book(db, second));
        assert.equal(await stored(env, paths(second).slot), null);
        assert.equal(await stored(env, paths(second).booking), null);
      }
      assert.deepEqual(await stored(env, paths(first).lock), first.lock);
    });

    test('one commit cannot carry two bookings for one ID', async () => {
      const a = request({ time: '11:00' });
      const b = request({ nationalId: a.nationalId, time: '11:15' });
      const batch = writeBatch(db);
      for (const r of [a, b]) {
        batch.set(doc(db, paths(r).slot), r.slot);
        batch.set(doc(db, paths(r).booking), r.booking);
      }
      batch.set(doc(db, paths(a).lock), a.lock);
      await assertFails(batch.commit());
      await assertSucceeds(commit(db, a));
    });

    test('is allowed again once the appointment date has passed', async () => {
      const today = cairoDate(new Date());
      const past = request({ date: addDays(today, -1) });
      await seed(env, past);

      const next = request({ nationalId: past.nationalId });
      assert.equal(await assertSucceeds(book(db, next)), 'saved');

      assert.deepEqual(await stored(env, paths(next).lock), next.lock);
      // History is kept.
      assert.ok(await stored(env, paths(past).slot));
      assert.ok(await stored(env, paths(past).booking));
    });

    test('is still refused on the appointment date and before it', async () => {
      const today = cairoDate(new Date());
      for (const date of [today, addDays(today, 1), addDays(today, 7)]) {
        const held = request({ date, time: '09:00' });
        await seed(env, held);
        await assertFails(
          commit(db, request({ nationalId: held.nationalId, time: '12:00' })),
        );
        await env.clearFirestore();
      }
    });

    test('an old lock cannot be replaced without a new booking', async () => {
      const past = request({ date: addDays(cairoDate(new Date()), -3) });
      await seed(env, past);

      const next = request({ nationalId: past.nationalId });
      await assertFails(commit(db, next, ['lock']));
      // Nor pointed at a booking that already exists.
      await assertFails(setDoc(doc(db, paths(past).lock), past.lock));
      const others = request();
      await assertSucceeds(commit(db, others));
      await assertFails(
        setDoc(doc(db, paths(past).lock), { ...others.lock }),
      );
    });
  });

  describe('linked documents', () => {
    test('none can be written without the other two', async () => {
      const r = request();
      for (const parts of [
        ['slot'],
        ['booking'],
        ['lock'],
        ['slot', 'booking'],
        ['slot', 'lock'],
        ['booking', 'lock'],
      ]) {
        await assertFails(commit(db, r, parts));
      }
      for (const name of ['slots', 'bookings', 'nationalIds']) {
        assert.equal(await count(env, name), 0);
      }
      await assertSucceeds(commit(db, r));
    });

    test('must agree with each other', async () => {
      const r = request();
      const otherDate = workingDaysAfter(cairoDate(new Date()))[3];
      for (const broken of [
        { slot: { ...r.slot, date: otherDate } },
        { slot: { ...r.slot, time: '10:15' } },
        { slot: { ...r.slot, branchId: 'giza_dokki' } },
        { booking: { ...r.booking, time: '10:15' } },
        { booking: { ...r.booking, date: otherDate } },
        { booking: { ...r.booking, nationalId: newNationalId() } },
        { lock: { ...r.lock, date: otherDate } },
        { lock: { ...r.lock, slotId: request({ time: '10:15' }).slotId } },
      ]) {
        await assertFails(commit(db, { ...r, ...broken }));
      }
      await assertSucceeds(commit(db, r));
    });

    test('accept no missing or extra fields', async () => {
      const r = request();
      const { time, ...slotWithoutTime } = r.slot;
      const { createdAt, ...bookingWithoutTime } = r.booking;
      for (const broken of [
        { slot: slotWithoutTime },
        { slot: { ...r.slot, nationalId: r.nationalId } },
        { booking: bookingWithoutTime },
        { booking: { ...r.booking, note: 'x' } },
        { booking: { ...r.booking, createdAt: Timestamp.fromMillis(0) } },
        { lock: { ...r.lock, note: 'x' } },
        { lock: { slotId: r.slotId } },
      ]) {
        await assertFails(commit(db, { ...r, ...broken }));
      }
      await assertSucceeds(commit(db, r));
    });
  });

  describe('nothing can be changed or deleted', () => {
    test('slots and bookings', async () => {
      const r = request();
      await commit(db, r);
      for (const path of [paths(r).slot, paths(r).booking, paths(r).lock]) {
        await assertFails(deleteDoc(doc(db, path)));
      }
      await assertFails(updateDoc(doc(db, paths(r).slot), { time: '11:00' }));
      await assertFails(setDoc(doc(db, paths(r).slot), r.slot));
      await assertFails(
        updateDoc(doc(db, paths(r).booking), { nationalId: newNationalId() }),
      );
      await assertFails(setDoc(doc(db, paths(r).booking), r.booking));
      await assertFails(updateDoc(doc(db, paths(r).lock), { date: '2000-01-02' }));
      // Another person cannot take over the booking by rewriting all three.
      await assertFails(commit(db, request()));
    });

    test('an expired lock cannot be deleted either', async () => {
      const past = request({ date: addDays(cairoDate(new Date()), -1) });
      await seed(env, past);
      await assertFails(deleteDoc(doc(db, paths(past).lock)));
      await assertFails(deleteDoc(doc(db, paths(past).booking)));
    });

    test('other collections are closed', async () => {
      await assertFails(setDoc(doc(db, 'anything/x'), { a: 1 }));
      await assertFails(getDoc(doc(db, 'anything/x')));
    });
  });

  describe('the slot reference', () => {
    test('must be 32 lowercase hexadecimal characters', async () => {
      for (const ref of [
        '',
        'abc',
        newRef().slice(1), // 31
        `${newRef()}0`, // 33
        newRef().toUpperCase(),
        `${newRef().slice(1)}g`,
        `${newRef().slice(2)} 0`,
      ]) {
        await assertFails(commit(db, request({ ref })));
      }
      for (const ref of [12345678, null, true, ['a'], { a: 1 }]) {
        await assertFails(commit(db, request({ ref })));
      }
      await assertSucceeds(commit(db, request()));
    });

    test('is required on the slot only', async () => {
      const r = request();
      const { ref, ...slotWithoutRef } = r.slot;
      await assertFails(commit(db, { ...r, slot: slotWithoutRef }));
      await assertFails(commit(db, { ...r, booking: { ...r.booking, ref } }));
      await assertFails(commit(db, { ...r, lock: { ...r.lock, ref } }));
      await assertSucceeds(commit(db, r));
    });

    test('cannot be changed once stored', async () => {
      const r = request();
      await commit(db, r);
      await assertFails(updateDoc(doc(db, paths(r).slot), { ref: newRef() }));
      await assertFails(setDoc(doc(db, paths(r).slot), { ...r.slot, ref: newRef() }));
      assert.equal((await stored(env, paths(r).slot)).ref, r.slot.ref);
    });

    test('tells our own booking from someone else\'s after a lost answer', async () => {
      const mine = request();
      await assertSucceeds(commit(db, mine));
      // The answer was lost; the app tries the same transaction again.
      assert.equal(await book(newClient(), mine), 'ours');
      // Someone else on the same slot.
      assert.equal(await book(newClient(), request()), 'taken');
      // Anyone can read the reference, and it is all the slot holds besides
      // branch, date and time.
      const read = (await getDoc(doc(newClient(), paths(mine).slot))).data();
      assert.deepEqual(Object.keys(read).sort(), ['branchId', 'date', 'ref', 'time']);
    });
  });

  describe('invalid input', () => {
    test('National ID', async () => {
      const bad = [
        '2950101123456', // 13 digits
        '295010112345678',
        '19501011234567', // century 1
        '49501011234567',
        '29500011234567', // month 00
        '29513011234567',
        '29501001234567', // day 00
        '29501321234567',
        '29502301234567', // 30 February
        '29504311234567', // 31 April
        '29902291234567', // 1999 was not a leap year
        '20002291234567', // nor was 1900
        '39912311234567', // born in the future
        '2950101123456a',
        '٢٩٥٠١٠١١٢٣٤٥٦٧', // the app converts these before sending
      ];
      for (const nationalId of bad) {
        await assertFails(commit(db, request({ nationalId })));
      }
      for (const nationalId of [
        '29602291234567', // 29 February 1996
        '30002291234567', // 29 February 2000
      ]) {
        await assertSucceeds(
          commit(db, request({ nationalId, time: nationalId[0] === '2' ? '09:00' : '09:15' })),
        );
      }
    });

    test('National ID that is not text', async () => {
      const r = request();
      await assertFails(
        commit(db, {
          ...r,
          booking: { ...r.booking, nationalId: Number(r.nationalId) },
        }),
      );
    });

    test('branch', async () => {
      for (const change of [
        { branchId: 'cairo_unknown' },
        { branchId: 'المقطم' },
        { branchName: 'الدقى' }, // another branch's name
        { branchName: 'فرع آخر' },
      ]) {
        await assertFails(commit(db, request(change)));
      }
      await assertSucceeds(commit(db, request()));
    });

    test('time', async () => {
      for (const time of ['08:45', '15:00', '10:10', '9:00', '1000', '24:00', 1000]) {
        await assertFails(commit(db, request({ time })));
      }
      await assertSucceeds(commit(db, request()));
    });

    test('date', async () => {
      const today = cairoDate(new Date());
      const dates = workingDaysAfter(today, 11);
      for (const date of [
        today,
        addDays(today, -1),
        dates[10], // the 11th working day
        addDays(today, 60),
        dates[0].replaceAll('-', '/'),
        `${dates[0]} `,
        'tomorrow',
      ]) {
        await assertFails(commit(db, request({ date })));
      }
      await assertSucceeds(commit(db, request({ date: dates[9] })));
    });

    test('a slot ID that does not match the slot', async () => {
      const r = request();
      const slotId = r.slotId.replace('_1000', '_1015');
      await assertFails(
        commit(db, { ...r, slotId, lock: { ...r.lock, slotId } }),
      );
    });
  });

  describe('many people at once', () => {
    test('only one gets the slot, reading first as the app does', async () => {
      const requests = Array.from({ length: 8 }, () => request());
      const results = await Promise.allSettled(
        requests.map((r) => book(newClient(), r)),
      );
      const saved = results.filter((r) => r.value === 'saved');
      assert.equal(saved.length, 1);
      // Exactly one of them would recognise the stored slot as its own.
      const stored_ = await stored(env, paths(requests[0]).slot);
      const winners = requests.filter((r) => r.slot.ref === stored_.ref);
      assert.equal(winners.length, 1);
      assert.equal(results[requests.indexOf(winners[0])].value, 'saved');
      for (const result of results) {
        if (result.status === 'rejected') {
          assert.equal(result.reason.code, 'permission-denied');
        }
      }
      for (const name of ['slots', 'bookings', 'nationalIds']) {
        assert.equal(await count(env, name), 1);
      }
    });

    test('only one gets the slot, writing blindly', async () => {
      const results = await Promise.allSettled(
        Array.from({ length: 8 }, () => commit(newClient(), request())),
      );
      assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
      assert.equal(await count(env, 'bookings'), 1);
      assert.equal(await count(env, 'nationalIds'), 1);
    });

    test('one ID gets only one of several slots', async () => {
      const nationalId = newNationalId();
      const results = await Promise.allSettled(
        SLOT_TIMES.slice(0, 8).map((time) =>
          book(newClient(), request({ nationalId, time })),
        ),
      );
      assert.equal(results.filter((r) => r.value === 'saved').length, 1);
      assert.equal(await count(env, 'slots'), 1);
      assert.equal(await count(env, 'bookings'), 1);
    });
  });
});

// ---- Tests of fixed moments ---------------------------------------------

const CLOCK = 'return request.time;';

function rulesAt(instant) {
  assert.equal(rules.split(CLOCK).length, 2, 'now() was not found');
  return rules.replace(CLOCK, `return timestamp.value(${instant.getTime()});`);
}

describe('booking window', () => {
  let env;

  after(() => env.cleanup());

  async function at(instant) {
    if (env) await env.cleanup();
    env = await environment('demo-nbe-clock', rulesAt(instant));
    await env.clearFirestore();
    return env.unauthenticatedContext().firestore();
  }

  /** Tries every date around [instant]; only the next 10 working days pass. */
  async function checkWindow(instant) {
    const db = await at(instant);
    const today = cairoDate(instant);
    const bookable = workingDaysAfter(today);
    for (let offset = -1; offset <= 18; offset++) {
      const date = addDays(today, offset);
      const attempt = commit(db, request({ date }));
      try {
        await (bookable.includes(date) ? assertSucceeds : assertFails)(attempt);
      } catch (error) {
        assert.fail(`at ${instant.toISOString()}, date ${date}: ${error.message}`);
      }
    }
    assert.equal(await count(env, 'bookings'), 10);
  }

  // Sunday 13 to Saturday 19 December 2026: every weekday as "today". This
  // also shows that Friday and Saturday are the days refused.
  for (let day = 13; day <= 19; day++) {
    test(`on ${day} December 2026`, () =>
      checkWindow(new Date(`2026-12-${day}T10:00:00Z`)));
  }

  // Cairo midnight is 22:00 UTC in winter and 21:00 UTC in summer.
  for (const [name, instant] of [
    ['last second of a winter day', '2026-12-13T21:59:59Z'],
    ['first second of a winter day', '2026-12-13T22:00:00Z'],
    ['last second of a summer day', '2027-07-04T20:59:59Z'],
    ['first second of a summer day', '2027-07-04T21:00:00Z'],
    ['repeated hour as summer time ends', '2027-10-28T21:30:00Z'],
  ]) {
    test(name, () => checkWindow(new Date(instant)));
  }

  test('a date that does not exist is refused', async () => {
    const db = await at(new Date('2027-02-25T10:00:00Z'));
    await assertFails(commit(db, request({ date: '2027-02-29' })));
    await assertSucceeds(commit(db, request({ date: '2027-03-01' })));
  });

  // The same ID, around Cairo midnight after its appointment.
  for (const [season, date, before, after] of [
    ['winter', '2026-12-14', '2026-12-14T21:59:59Z', '2026-12-14T22:00:00Z'],
    ['summer', '2027-07-05', '2027-07-05T20:59:59Z', '2027-07-05T21:00:00Z'],
    // A 25-hour day: its appointment date ends at 22:00 UTC, not 21:00.
    ['end of summer', '2027-10-28', '2027-10-28T21:59:59Z', '2027-10-28T22:00:00Z'],
  ]) {
    test(`an ID is free again at Cairo midnight (${season})`, async () => {
      let db = await at(new Date(new Date(before).getTime() - 2 * 86400000));
      const first = request({ date });
      await assertSucceeds(commit(db, first));
      const next = () =>
        request({ nationalId: first.nationalId, date: workingDaysAfter(date)[2] });

      // Changing the clock must keep the data.
      await env.cleanup();
      env = await environment('demo-nbe-clock', rulesAt(new Date(before)));
      db = env.unauthenticatedContext().firestore();
      await assertFails(commit(db, next()));

      await env.cleanup();
      env = await environment('demo-nbe-clock', rulesAt(new Date(after)));
      db = env.unauthenticatedContext().firestore();
      await assertSucceeds(commit(db, next()));
    });
  }
});

// ---- Cairo dates, moment by moment --------------------------------------

describe('Cairo date in the rules', () => {
  let env;
  let db;

  before(async () => {
    // A path that only answers when the rules agree on the date.
    const probe = `
    match /probe/{millis}/dates/{date} {
      allow get: if cairoDate(timestamp.value(int(millis))) == toDate(date);
    }
  }
}`;
    env = await environment('demo-nbe-probe', rules.replace(/\s*}\s*}\s*$/, probe));
    db = env.unauthenticatedContext().firestore();
  });
  after(() => env.cleanup());

  const probe = (instant, date) =>
    getDoc(doc(db, `probe/${instant.getTime()}/dates/${date}`));

  async function checkAll(instants) {
    for (let i = 0; i < instants.length; i += 50) {
      await Promise.all(
        instants.slice(i, i + 50).map(async (instant) => {
          const date = cairoDate(instant);
          try {
            await assertSucceeds(probe(instant, date));
          } catch {
            assert.fail(`${instant.toISOString()} is ${date} in Cairo`);
          }
        }),
      );
    }
  }

  /** Both sides of 21:00 and 22:00 UTC: the two possible Cairo midnights. */
  const around = (date) =>
    ['20:59:59', '21:00:00', '21:59:59', '22:00:00'].map(
      (time) => new Date(`${date}T${time}Z`),
    );

  test('knows Egyptian summer time', () => {
    assert.equal(cairoDate(new Date('2027-07-04T21:00:00Z')), '2027-07-05');
    assert.equal(cairoDate(new Date('2027-01-04T21:00:00Z')), '2027-01-04');
  });

  test('the probe refuses a wrong date', async () => {
    await assertFails(probe(new Date('2027-07-04T12:00:00Z'), '2027-07-05'));
  });

  test('matches at every midnight of 2027', async () => {
    const instants = [];
    for (let date = '2027-01-01'; date < '2028-01-01'; date = addDays(date, 1)) {
      instants.push(...around(date));
    }
    await checkAll(instants);
  });

  test('matches where summer time starts and ends, 2026 to 2035', async () => {
    const instants = [];
    for (let year = 2026; year <= 2035; year++) {
      for (const [from, to] of [
        [`${year}-04-22`, `${year}-05-03`],
        [`${year}-10-22`, `${year}-11-03`],
      ]) {
        for (let date = from; date < to; date = addDays(date, 1)) {
          instants.push(...around(date));
        }
      }
    }
    await checkAll(instants);
  });
});
