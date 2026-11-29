#!/usr/bin/env node
/**
 * KİK App — config/professions Firestore seed script'i.
 *
 * Kullanım (Local Emulator — ek bağımlılık gerektirmez, Node 18+):
 *   FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_PROJECT_ID=demo-kikapp \
 *     node firebase/seed/seed_professions.mjs
 *
 * Kullanım (Canlı/Dev Firebase Projesi — GOOGLE_APPLICATION_CREDENTIALS + firebase-admin):
 *   GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json \
 *     node firebase/seed/seed_professions.mjs
 */

import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const dataPath = resolve(__dirname, 'professions.json');
const payload = JSON.parse(readFileSync(dataPath, 'utf8'));

function toFirestoreValue(value) {
  if (value === null || value === undefined) return { nullValue: null };
  if (typeof value === 'boolean') return { booleanValue: value };
  if (typeof value === 'number') {
    return Number.isInteger(value)
      ? { integerValue: String(value) }
      : { doubleValue: value };
  }
  if (typeof value === 'string') return { stringValue: value };
  if (Array.isArray(value)) {
    return { arrayValue: { values: value.map(toFirestoreValue) } };
  }
  if (typeof value === 'object') {
    const fields = {};
    for (const [k, v] of Object.entries(value)) {
      fields[k] = toFirestoreValue(v);
    }
    return { mapValue: { fields } };
  }
  throw new Error(`Desteklenmeyen veri tipi: ${typeof value}`);
}

async function seedEmulator(emulatorHost, projectId) {
  const url = `http://${emulatorHost}/v1/projects/${projectId}/databases/(default)/documents/config/professions`;
  const body = {
    fields: {
      version: toFirestoreValue(payload.version),
      items: toFirestoreValue(payload.items),
    },
  };

  const response = await fetch(url, {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      // Emülatörde güvenlik kurallarını admin olarak aşmak için:
      Authorization: 'Bearer owner',
    },
    body: JSON.stringify(body),
  });

  if (!response.ok) {
    const errText = await response.text();
    throw new Error(`Emulator seed başarısız (${response.status}): ${errText}`);
  }

  console.log(
    `[OK] Emülatöre yüklendi -> ${projectId} / config/professions (version: ${payload.version}, meslek: ${payload.items.length})`,
  );
}

async function seedWithAdminSdk() {
  let admin;
  try {
    admin = await import('firebase-admin');
  } catch {
    console.error(
      'Canlı proje seed için `firebase-admin` kurulu olmalı (npm i -D firebase-admin) veya emülatör için FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 ayarlanmalı.',
    );
    process.exit(1);
  }

  const app = admin.default.apps.length
    ? admin.default.app()
    : admin.default.initializeApp({
        credential: admin.default.credential.applicationDefault(),
      });

  await app.firestore().doc('config/professions').set(payload, { merge: false });
  console.log(
    `[OK] Firestore'a yüklendi -> config/professions (version: ${payload.version}, meslek: ${payload.items.length})`,
  );
}

async function main() {
  const emulatorHost = process.env.FIRESTORE_EMULATOR_HOST;
  const projectId = process.env.FIREBASE_PROJECT_ID || 'demo-kikapp';

  if (emulatorHost) {
    await seedEmulator(emulatorHost, projectId);
  } else {
    await seedWithAdminSdk();
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
