// Fills your Firestore with the starter bins, neighbourhoods, schools, rewards and city goal,
// and writes a printable QR code for every bin into ./bin-qr-codes/.
//
//   node tool/seed/seed.mjs path/to/service-account.json              seed everything (safe to re-run)
//   node tool/seed/seed.mjs path/to/service-account.json --qr-only    only make the QR code files
//   node tool/seed/seed.mjs path/to/service-account.json --new-month  reset the city goal counter to 0
//   node tool/seed/seed.mjs path/to/service-account.json --admin UID  make a user an admin (can edit bins/rewards)
//
// Service account key: Firebase console → Project settings → Service accounts → Generate new private key.
// Keep that file secret and out of Git.
import { readFileSync, mkdirSync, writeFileSync } from 'node:fs';
import QRCode from 'qrcode';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';
import { BINS, GROUPS, REWARDS, GOAL } from './seed-data.js';

const [keyPath, ...flags] = process.argv.slice(2);
const flag = (f) => flags.includes(f);

async function makeQrCodes() {
  mkdirSync(new URL('./bin-qr-codes', import.meta.url), { recursive: true });
  for (const b of BINS) {
    const qr = await QRCode.toString(`BINGO:${b.id}`, { type: 'svg', margin: 0, color: { dark: '#15241C' } });
    const inner = qr.replace(/^<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '');
    const vb = qr.match(/viewBox="([^"]+)"/)[1].split(' ').map(Number);
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="80mm" height="100mm" viewBox="0 0 400 500">
  <rect width="400" height="500" rx="28" fill="#163F2C"/>
  <rect x="30" y="30" width="340" height="340" rx="20" fill="#fff"/>
  <svg x="55" y="55" width="290" height="290" viewBox="0 0 ${vb[2]} ${vb[3]}">${inner}</svg>
  <text x="200" y="420" text-anchor="middle" font-family="Inter, Arial, sans-serif" font-size="40" font-weight="800" fill="#F5C833">BIN ${b.number}</text>
  <text x="200" y="462" text-anchor="middle" font-family="Inter, Arial, sans-serif" font-size="20" fill="#fff">${b.name} · scan with BinGo</text>
</svg>`;
    writeFileSync(new URL(`./bin-qr-codes/${b.id}.svg`, import.meta.url), svg);
  }
  console.log(`✓ ${BINS.length} QR codes written to tool/seed/bin-qr-codes (open in a browser and print)`);
}

if (!keyPath) {
  console.error('Usage: node tool/seed/seed.mjs path/to/service-account.json [--qr-only | --new-month | --admin UID]');
  process.exit(1);
}

await makeQrCodes();
if (flag('--qr-only')) process.exit(0);

initializeApp({ credential: cert(JSON.parse(readFileSync(keyPath, 'utf8'))) });
const db = getFirestore();

if (flag('--admin')) {
  const uid = flags[flags.indexOf('--admin') + 1];
  await getAuth().setCustomUserClaims(uid, { admin: true });
  console.log(`✓ ${uid} is now an admin (they need to sign out and in again)`);
  process.exit(0);
}

if (flag('--new-month')) {
  await db.doc('goals/current').set({ count: 0 }, { merge: true });
  console.log('✓ City goal counter reset to 0');
  process.exit(0);
}

const batch = db.batch();
for (const g of GROUPS) {
  batch.set(db.doc(`groups/${g.id}`), { type: g.type, name: g.name }, { merge: true });
}
for (const b of BINS) {
  const { id, ...data } = b;
  batch.set(db.doc(`bins/${id}`), { ...data, reportCount: 0, lastEmptiedAt: FieldValue.serverTimestamp() }, { merge: true });
}
for (const r of REWARDS) {
  const { id, ...data } = r;
  batch.set(db.doc(`rewards/${id}`), { ...data, active: true }, { merge: true });
}
const goal = await db.doc('goals/current').get();
batch.set(db.doc('goals/current'), { title: GOAL.title, target: GOAL.target, ...(goal.exists ? {} : { count: 0 }) }, { merge: true });
await batch.commit();
console.log(`✓ Seeded ${GROUPS.length} groups, ${BINS.length} bins, ${REWARDS.length} rewards and the city goal`);
