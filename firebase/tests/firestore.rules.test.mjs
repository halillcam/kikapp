/**
 * KİK App — Firestore Security Rules kapsamlı doğrulama test paketi.
 *
 * Sıfır harici npm bağımlılığı ile Node 18+ (`node:test`) ve Firebase Local
 * Emulator Suite (Auth `9099` + Firestore `8080`) üzerinde çalışır.
 *
 * Çalıştırma:
 *   npx firebase-tools emulators:exec --project demo-kikapp --only auth,firestore \
 *     "node --test firebase/tests/firestore.rules.test.mjs"
 */

import test, { before, describe } from 'node:test';
import assert from 'node:assert/strict';

const PROJECT_ID = process.env.FIREBASE_PROJECT_ID || 'demo-kikapp';
const FIRESTORE_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
const AUTH_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';

const DOCS_BASE = `http://${FIRESTORE_HOST}/v1/projects/${PROJECT_ID}/databases/(default)/documents`;
const COMMIT_URL = `${DOCS_BASE}:commit`;
const RUN_QUERY_URL = `${DOCS_BASE}:runQuery`;
const CLEAR_URL = `http://${FIRESTORE_HOST}/emulator/v1/projects/${PROJECT_ID}/databases/(default)/documents`;

function docName(path) {
  return `projects/${PROJECT_ID}/databases/(default)/documents/${path}`;
}

function toValue(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') {
    return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  }
  if (typeof v === 'string') return { stringValue: v };
  if (Array.isArray(v)) {
    return { arrayValue: { values: v.map(toValue) } };
  }
  if (typeof v === 'object') {
    const fields = {};
    for (const [k, val] of Object.entries(v)) {
      fields[k] = toValue(val);
    }
    return { mapValue: { fields } };
  }
  throw new Error(`Unsupported value type: ${typeof v}`);
}

function toFields(obj) {
  const fields = {};
  for (const [k, v] of Object.entries(obj)) {
    fields[k] = toValue(v);
  }
  return fields;
}

function utcMonthKey(date = new Date()) {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, '0');
  return `${y}${m}`;
}

async function clearFirestore() {
  const res = await fetch(CLEAR_URL, { method: 'DELETE' });
  assert.equal(res.status, 200, 'Firestore emulator temizlenemedi');
}

async function createAuthUser(email, password = 'password123') {
  const url = `http://${AUTH_HOST}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-api-key`;
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  const body = await res.json();
  if (!res.ok) {
    throw new Error(`Auth signUp failed (${res.status}): ${JSON.stringify(body)}`);
  }
  return { uid: body.localId, token: body.idToken, email };
}

async function adminSet(path, data) {
  const res = await fetch(`${DOCS_BASE}/${path}`, {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      Authorization: 'Bearer owner',
    },
    body: JSON.stringify({ fields: toFields(data) }),
  });
  if (!res.ok) {
    throw new Error(`adminSet(${path}) failed ${res.status}: ${await res.text()}`);
  }
}

async function getDoc(path, token) {
  const headers = token ? { Authorization: `Bearer ${token}` } : {};
  return fetch(`${DOCS_BASE}/${path}`, { method: 'GET', headers });
}

async function deleteDoc(path, token) {
  const headers = token ? { Authorization: `Bearer ${token}` } : {};
  return fetch(`${DOCS_BASE}/${path}`, { method: 'DELETE', headers });
}

async function commitWrites(writes, token) {
  const headers = {
    'Content-Type': 'application/json',
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
  };
  return fetch(COMMIT_URL, {
    method: 'POST',
    headers,
    body: JSON.stringify({ writes }),
  });
}

async function createDoc(path, data, token, extraTransforms = []) {
  const write = {
    update: { name: docName(path), fields: toFields(data) },
    currentDocument: { exists: false },
  };
  if (extraTransforms.length > 0) {
    write.updateTransforms = extraTransforms;
  }
  return commitWrites([write], token);
}

async function updateDoc(path, data, token, maskFields = null) {
  const write = {
    update: { name: docName(path), fields: toFields(data) },
    currentDocument: { exists: true },
  };
  if (maskFields) {
    write.updateMask = { fieldPaths: maskFields };
  }
  return commitWrites([write], token);
}

async function runQuery(structuredQuery, token) {
  const headers = {
    'Content-Type': 'application/json',
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
  };
  return fetch(RUN_QUERY_URL, {
    method: 'POST',
    headers,
    body: JSON.stringify({ structuredQuery }),
  });
}

async function expectAllow(res, label) {
  if (!res.ok) {
    const txt = await res.text();
    assert.fail(`${label}: ALLOW bekleniyordu, ${res.status} döndü -> ${txt}`);
  }
}

async function expectDeny(res, label) {
  if (res.ok) {
    assert.fail(`${label}: DENY (403/400/409) bekleniyordu ama ${res.status} (ALLOW) döndü`);
  }
  assert.ok(
    res.status === 403 || res.status === 409 || res.status === 400,
    `${label}: beklenmeyen hata kodu ${res.status}`,
  );
}

// Kullanıcı fixture'ları
let seekerWithConsent;
let seekerNoConsent;
let seekerNoCv;
let empSubscribed;
let empUnsubscribed;
let empOther;
let partner;
let freshUser;

const now = new Date();
const validEndDate = new Date(now.getTime() + 10 * 24 * 60 * 60 * 1000);
const tooLateEndDate = new Date(now.getTime() + 35 * 24 * 60 * 60 * 1000);

before(async () => {
  await clearFirestore();

  const stamp = Date.now();
  seekerWithConsent = await createAuthUser(`seeker_consent_${stamp}@test.com`);
  seekerNoConsent = await createAuthUser(`seeker_noconsent_${stamp}@test.com`);
  seekerNoCv = await createAuthUser(`seeker_nocv_${stamp}@test.com`);
  empSubscribed = await createAuthUser(`emp_sub_${stamp}@test.com`);
  empUnsubscribed = await createAuthUser(`emp_unsub_${stamp}@test.com`);
  empOther = await createAuthUser(`emp_other_${stamp}@test.com`);
  partner = await createAuthUser(`partner_${stamp}@test.com`);
  freshUser = await createAuthUser(`fresh_${stamp}@test.com`);

  // Seed config/professions
  await adminSet('config/professions', {
    version: 2,
    items: [{ id: 'yazilim_gelistirici', name: 'Yazılım Geliştirici', requiresSkills: true }],
  });

  // Seed users
  await adminSet(`users/${seekerWithConsent.uid}`, {
    role: 'jobSeeker',
    fullName: 'Ayşe Demir',
    email: seekerWithConsent.email,
    phone: '05321112233',
    professions: ['yazilim_gelistirici'],
    interestKeys: ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
    consentListing: { accepted: true, acceptedAt: now, version: 'v1.0-mvp' },
  });

  await adminSet(`users/${seekerNoConsent.uid}`, {
    role: 'jobSeeker',
    fullName: 'Ali Gizli',
    email: seekerNoConsent.email,
    phone: '05321112244',
    professions: ['boyaci'],
    interestKeys: ['boyaci'],
    consentListing: { accepted: false, acceptedAt: now, version: 'v1.0-mvp' },
  });

  await adminSet(`users/${seekerNoCv.uid}`, {
    role: 'jobSeeker',
    fullName: 'Veli Cvsiz',
    email: seekerNoCv.email,
    phone: '05321112255',
    professions: ['yazilim_gelistirici'],
    interestKeys: ['yazilim_gelistirici'],
    consentListing: { accepted: true, acceptedAt: now, version: 'v1.0-mvp' },
  });

  await adminSet(`users/${empSubscribed.uid}`, {
    role: 'employer',
    fullName: 'Mehmet Kaya',
    companyTitle: 'Kaya A.Ş.',
    email: empSubscribed.email,
    isSubscribed: true,
  });

  await adminSet(`users/${empUnsubscribed.uid}`, {
    role: 'employer',
    fullName: 'Hasan Abonesiz',
    companyTitle: 'Abonesiz Ltd.',
    email: empUnsubscribed.email,
    isSubscribed: false,
  });

  await adminSet(`users/${empOther.uid}`, {
    role: 'employer',
    fullName: 'Diğer İşveren',
    companyTitle: 'Diğer Ltd.',
    email: empOther.email,
    isSubscribed: true,
  });

  await adminSet(`users/${partner.uid}`, {
    role: 'campaignPartner',
    fullName: 'Kampanya Yetkilisi',
    companyName: 'Kahve Evi',
    email: partner.email,
  });

  // Seed CVs (seekerWithConsent & seekerNoConsent have CVs; seekerNoCv does not)
  await adminSet(`cvs/${seekerWithConsent.uid}`, {
    ad: 'Ayşe',
    soyad: 'Demir',
    telefon: '05321112233',
    mail: seekerWithConsent.email,
    son3Is: [],
  });

  await adminSet(`cvs/${seekerNoConsent.uid}`, {
    ad: 'Ali',
    soyad: 'Gizli',
    telefon: '05321112244',
    mail: seekerNoConsent.email,
    son3Is: [],
  });

  // Seed open normal job and open daily job owned by empSubscribed
  await adminSet('jobs/job_open_1', {
    ownerUid: empSubscribed.uid,
    title: 'Flutter Geliştirici',
    subtitle: 'Mobil ekip',
    description: 'Flutter ile uygulama geliştirme',
    salaryRange: '50K - 70K',
    profession: 'yazilim_gelistirici',
    subProfession: 'yazilim_gelistirici.mobil',
    tags: ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
    jobType: 'fullTime',
    requiresSkills: true,
    requiredSkills: 'Flutter, Dart',
    status: 'open',
    createdAt: now,
    updatedAt: now,
  });

  await adminSet('dailyJobs/daily_open_1', {
    ownerUid: empSubscribed.uid,
    title: 'Günlük Boya İşi',
    profession: 'boyaci',
    subProfession: 'boyaci.ic_cephe',
    tags: ['boyaci', 'boyaci.ic_cephe'],
    dailyBudget: 1800,
    location: 'Kadıköy',
    timeRange: '09:00 - 17:00',
    requirements: ['Kendi ekipmanı'],
    requiresSkills: false,
    requiredSkills: '',
    status: 'open',
    createdAt: now,
    updatedAt: now,
  });
});

describe('1. Rol Yükseltme & Kullanıcı Kuralları', () => {
  test('Kayıtta campaignPartner rolü seçilmesi reddedilir', async () => {
    const res = await createDoc(
      `users/${freshUser.uid}`,
      { role: 'campaignPartner', fullName: 'Hileci', email: freshUser.email },
      freshUser.token,
    );
    await expectDeny(res, 'campaignPartner self-register');
  });

  test('Kayıtta isSubscribed=true gönderilmesi reddedilir', async () => {
    const res = await createDoc(
      `users/${freshUser.uid}`,
      {
        role: 'employer',
        fullName: 'Hileci İşveren',
        email: freshUser.email,
        isSubscribed: true,
      },
      freshUser.token,
    );
    await expectDeny(res, 'self-subscribe on create');
  });

  test('Kayıtta jobSeeker rolü kabul edilir, ardından role değiştirme reddedilir', async () => {
    const createRes = await createDoc(
      `users/${freshUser.uid}`,
      {
        role: 'jobSeeker',
        fullName: 'Yeni Aday',
        email: freshUser.email,
        isSubscribed: false,
      },
      freshUser.token,
    );
    await expectAllow(createRes, 'valid jobSeeker create');

    const escalateRes = await updateDoc(
      `users/${freshUser.uid}`,
      { role: 'employer' },
      freshUser.token,
      ['role'],
    );
    await expectDeny(escalateRes, 'role escalation jobSeeker -> employer');

    const subHackRes = await updateDoc(
      `users/${freshUser.uid}`,
      { isSubscribed: true },
      freshUser.token,
      ['isSubscribed'],
    );
    await expectDeny(subHackRes, 'jobSeeker setting isSubscribed');
  });

  test('Kullanıcı kendi users dokümanını silemez', async () => {
    const res = await deleteDoc(`users/${seekerWithConsent.uid}`, seekerWithConsent.token);
    await expectDeny(res, 'user self-delete');
  });
});

describe('2. campaignPartner İzolasyonu', () => {
  test('campaignPartner jobs, dailyJobs, applications, cvs ve diğer users okuyamaz', async () => {
    await expectDeny(await getDoc('jobs/job_open_1', partner.token), 'partner read job');
    await expectDeny(await getDoc('dailyJobs/daily_open_1', partner.token), 'partner read dailyJob');
    await expectDeny(
      await getDoc(`cvs/${seekerWithConsent.uid}`, partner.token),
      'partner read cv',
    );
    await expectDeny(
      await getDoc(`users/${seekerWithConsent.uid}`, partner.token),
      'partner read other user',
    );
    await expectDeny(
      await runQuery(
        {
          from: [{ collectionId: 'applications' }],
          limit: 5,
        },
        partner.token,
      ),
      'partner list applications',
    );
    await expectAllow(await getDoc(`users/${partner.uid}`, partner.token), 'partner read self');
  });
});

describe('3. Abonesiz İş Veren & Açık Rıza (consentListing) Kontrolleri', () => {
  test('Abonesiz iş veren kayıtlı iş arayan profilini ve CV okuyamaz', async () => {
    await expectDeny(
      await getDoc(`users/${seekerWithConsent.uid}`, empUnsubscribed.token),
      'unsubscribed employer read seeker profile',
    );
    await expectDeny(
      await getDoc(`cvs/${seekerWithConsent.uid}`, empUnsubscribed.token),
      'unsubscribed employer read seeker cv',
    );
  });

  test('Abone iş veren consentListing.accepted == false olan iş arayanı ve CV okuyamaz', async () => {
    await expectDeny(
      await getDoc(`users/${seekerNoConsent.uid}`, empSubscribed.token),
      'subscribed employer read no-consent user',
    );
    await expectDeny(
      await getDoc(`cvs/${seekerNoConsent.uid}`, empSubscribed.token),
      'subscribed employer read no-consent cv',
    );
  });

  test('Abone iş veren consentListing.accepted == true olan iş arayanı ve CV okuyabilir', async () => {
    await expectAllow(
      await getDoc(`users/${seekerWithConsent.uid}`, empSubscribed.token),
      'subscribed employer read consented user',
    );
    await expectAllow(
      await getDoc(`cvs/${seekerWithConsent.uid}`, empSubscribed.token),
      'subscribed employer read consented cv',
    );
  });
});

describe('4. İlan Oluşturma, tags, requiresSkills ve Düzenleme Kilidi', () => {
  test('Abonesiz iş veren ilan açamaz; tags.size() != 2 ve hatalı requiresSkills tipi reddedilir', async () => {
    await expectDeny(
      await createDoc(
        'jobs/job_unsub_fail',
        {
          ownerUid: empUnsubscribed.uid,
          title: 'Abonesiz İlan',
          profession: 'yazilim_gelistirici',
          subProfession: 'yazilim_gelistirici.web',
          tags: ['yazilim_gelistirici', 'yazilim_gelistirici.web'],
          jobType: 'fullTime',
          status: 'open',
        },
        empUnsubscribed.token,
      ),
      'unsubscribed employer create job',
    );

    await expectDeny(
      await createDoc(
        'jobs/job_bad_tags',
        {
          ownerUid: empSubscribed.uid,
          title: 'Hatalı Tag',
          profession: 'yazilim_gelistirici',
          subProfession: 'yazilim_gelistirici.web',
          tags: ['yazilim_gelistirici'],
          jobType: 'fullTime',
          status: 'open',
        },
        empSubscribed.token,
      ),
      'tags.size() != 2',
    );

    await expectDeny(
      await createDoc(
        'jobs/job_bad_skills_type',
        {
          ownerUid: empSubscribed.uid,
          title: 'Hatalı Tip',
          profession: 'yazilim_gelistirici',
          subProfession: 'yazilim_gelistirici.web',
          tags: ['yazilim_gelistirici', 'yazilim_gelistirici.web'],
          jobType: 'fullTime',
          requiresSkills: 'yes',
          status: 'open',
        },
        empSubscribed.token,
      ),
      'requiresSkills non-bool',
    );
  });

  test('İlan düzenlemede profession/subProfession/jobType/tags kilitli; requiresSkills düzenlenebilir', async () => {
    await expectDeny(
      await updateDoc(
        'jobs/job_open_1',
        { profession: 'boyaci' },
        empSubscribed.token,
        ['profession'],
      ),
      'change profession on edit',
    );

    await expectDeny(
      await updateDoc(
        'jobs/job_open_1',
        { subProfession: 'yazilim_gelistirici.web' },
        empSubscribed.token,
        ['subProfession'],
      ),
      'change subProfession on edit',
    );

    await expectDeny(
      await updateDoc(
        'jobs/job_open_1',
        { jobType: 'partTime' },
        empSubscribed.token,
        ['jobType'],
      ),
      'change jobType on edit',
    );

    await expectDeny(
      await updateDoc(
        'jobs/job_open_1',
        { tags: ['boyaci', 'boyaci.ic_cephe'] },
        empSubscribed.token,
        ['tags'],
      ),
      'change tags on edit',
    );

    await expectAllow(
      await updateDoc(
        'jobs/job_open_1',
        {
          title: 'Kıdemli Flutter Geliştirici',
          requiresSkills: true,
          requiredSkills: 'Flutter, Dart, Firebase',
          updatedAt: new Date(),
        },
        empSubscribed.token,
        ['title', 'requiresSkills', 'requiredSkills', 'updatedAt'],
      ),
      'edit title and requiresSkills',
    );
  });
});

describe('5. Başvuru & Şikayet Kuralları (Çift Başvuru, CV Kontrolü, Reports)', () => {
  test('CV dokümanı olmayan veya cvSnapshot eksik normal başvuru reddedilir', async () => {
    await expectDeny(
      await createDoc(
        `applications/job_open_1_${seekerNoCv.uid}`,
        {
          jobId: 'job_open_1',
          jobType: 'normal',
          applicantUid: seekerNoCv.uid,
          employerUid: empSubscribed.uid,
          status: 'pending',
          shareConsentAt: now,
          cvSnapshot: { ad: 'Veli', soyad: 'Cvsiz' },
        },
        seekerNoCv.token,
      ),
      'normal apply without CV doc',
    );

    await expectDeny(
      await createDoc(
        `applications/job_open_1_${seekerWithConsent.uid}`,
        {
          jobId: 'job_open_1',
          jobType: 'normal',
          applicantUid: seekerWithConsent.uid,
          employerUid: empSubscribed.uid,
          status: 'pending',
          shareConsentAt: now,
        },
        seekerWithConsent.token,
      ),
      'normal apply without cvSnapshot',
    );
  });

  test('Geçerli normal başvuru kabul edilir; aynı ilana çift başvuru reddedilir', async () => {
    const appPath = `applications/job_open_1_${seekerWithConsent.uid}`;
    const payload = {
      jobId: 'job_open_1',
      jobType: 'normal',
      applicantUid: seekerWithConsent.uid,
      employerUid: empSubscribed.uid,
      jobTitle: 'Flutter Geliştirici',
      applicantName: 'Ayşe Demir',
      status: 'pending',
      shareConsentAt: now,
      cvSnapshot: { ad: 'Ayşe', soyad: 'Demir', telefon: '05321112233' },
    };

    await expectAllow(
      await createDoc(appPath, payload, seekerWithConsent.token),
      'first valid normal application',
    );

    // Çift başvuru (aynı doc ID ile create) reddedilir
    await expectDeny(
      await createDoc(appPath, payload, seekerWithConsent.token),
      'duplicate application',
    );

    // Yanlış doc ID formatıyla ikinci başvuru da reddedilir
    await expectDeny(
      await createDoc('applications/arbitrary_id', payload, seekerWithConsent.token),
      'wrong application docId',
    );
  });

  test('Şikayet create kabul edilir; çift şikayet ve reports okuma reddedilir', async () => {
    const reportPath = `reports/job_open_1_${seekerWithConsent.uid}`;
    const payload = {
      jobId: 'job_open_1',
      jobType: 'normal',
      reporterUid: seekerWithConsent.uid,
      reason: 'Yanıltıcı ilan',
      note: 'Detay',
      createdAt: now,
    };

    await expectAllow(
      await createDoc(reportPath, payload, seekerWithConsent.token),
      'first valid report',
    );

    await expectDeny(
      await createDoc(reportPath, payload, seekerWithConsent.token),
      'duplicate report',
    );

    await expectDeny(
      await getDoc(reportPath, seekerWithConsent.token),
      'seeker read report',
    );

    await expectDeny(
      await getDoc(reportPath, empSubscribed.token),
      'employer read report',
    );
  });
});

describe('6. Kampanya & Aylık Kota Kuralları', () => {
  const monthKey = utcMonthKey();
  const quotaPath = `campaignQuota/${partner?.uid || 'placeholder'}_${monthKey}`;

  function buildCampaignBatch(campaignId, nextQuotaCount, overrides = {}) {
    const actualQuotaPath = `campaignQuota/${partner.uid}_${monthKey}`;
    const campaignData = {
      ownerUid: partner.uid,
      companyName: 'Kahve Evi',
      product: 'Filtre Kahve',
      discountPercent: 25,
      endDate: validEndDate,
      ...overrides,
    };

    return [
      {
        update: {
          name: docName(`campaigns/${campaignId}`),
          fields: toFields(campaignData),
        },
        currentDocument: { exists: false },
        updateTransforms: [
          { fieldPath: 'createdAt', setToServerValue: 'REQUEST_TIME' },
        ],
      },
      {
        update: {
          name: docName(actualQuotaPath),
          fields: toFields({ count: nextQuotaCount }),
        },
        currentDocument: { exists: nextQuotaCount > 1 },
      },
    ];
  }

  test('Batch dışı kampanya, endDate > +30 gün ve discountPercent 1-100 dışı reddedilir', async () => {
    // Batch dışı (kota yazılmadan)
    await expectDeny(
      await createDoc(
        'campaigns/camp_no_batch',
        {
          ownerUid: partner.uid,
          companyName: 'Kahve Evi',
          product: 'Latte',
          discountPercent: 20,
          endDate: validEndDate,
        },
        partner.token,
        [{ fieldPath: 'createdAt', setToServerValue: 'REQUEST_TIME' }],
      ),
      'campaign without quota batch',
    );

    // endDate > +30 gün
    await expectDeny(
      await commitWrites(
        buildCampaignBatch('camp_late', 1, { endDate: tooLateEndDate }),
        partner.token,
      ),
      'campaign endDate > +30d',
    );

    // discountPercent 0 ve 101
    await expectDeny(
      await commitWrites(
        buildCampaignBatch('camp_disc_0', 1, { discountPercent: 0 }),
        partner.token,
      ),
      'discountPercent = 0',
    );
    await expectDeny(
      await commitWrites(
        buildCampaignBatch('camp_disc_101', 1, { discountPercent: 101 }),
        partner.token,
      ),
      'discountPercent = 101',
    );
  });

  test('Aylık 3 kampanya batch ile kabul edilir; 4. kampanya, kota azaltma ve kota silme reddedilir', async () => {
    await expectAllow(
      await commitWrites(buildCampaignBatch('camp_1', 1), partner.token),
      'campaign #1',
    );
    await expectAllow(
      await commitWrites(buildCampaignBatch('camp_2', 2), partner.token),
      'campaign #2',
    );
    await expectAllow(
      await commitWrites(buildCampaignBatch('camp_3', 3), partner.token),
      'campaign #3',
    );

    // 4. kampanya -> kota > 3 reddedilir
    await expectDeny(
      await commitWrites(buildCampaignBatch('camp_4', 4), partner.token),
      'campaign #4 exceeds monthly quota 3',
    );

    const actualQuotaPath = `campaignQuota/${partner.uid}_${monthKey}`;

    // Kota azaltma reddedilir
    await expectDeny(
      await updateDoc(actualQuotaPath, { count: 2 }, partner.token, ['count']),
      'decrement campaignQuota',
    );

    // Kota silme reddedilir
    await expectDeny(
      await deleteDoc(actualQuotaPath, partner.token),
      'delete campaignQuota',
    );

    // Kampanyanın kendisi sahibi tarafından silinebilir (kota azalmaz)
    await expectAllow(
      await deleteDoc('campaigns/camp_1', partner.token),
      'partner delete own campaign',
    );
    void quotaPath;
  });
});
