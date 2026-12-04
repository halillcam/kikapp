#!/usr/bin/env node
/**
 * KİK App — config/professions Cloud Firestore seed script'i.
 *
 * Kullanım:
 *   GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json \
 *     node firebase/seed/seed_professions.mjs
 */

import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const dataPath = resolve(__dirname, 'professions.json');
const payload = JSON.parse(readFileSync(dataPath, 'utf8'));

async function main() {
  const { initializeApp, getApps, applicationDefault } = await import(
    'firebase-admin/app'
  );
  const { getFirestore } = await import('firebase-admin/firestore');

  const app = getApps().length
    ? getApps()[0]
    : initializeApp({ credential: applicationDefault() });

  await getFirestore(app)
    .doc('config/professions')
    .set(payload, { merge: false });

  console.log(
    `[OK] Firestore'a yüklendi -> config/professions (version: ${payload.version}, meslek: ${payload.items.length})`,
  );
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
