#!/usr/bin/env node
/**
 * KİK App — Canlı Cloud Firebase MVP demo hesapları ve hazır test verisi seed script'i.
 *
 * Oluşturulan hesaplar (tümü emailVerified=true, şifre: 12345678):
 * - isarayan@kikapp.test          (İş Arayan: Yazılım Mobil + Kurye, CV + açık rıza)
 * - isveren@kikapp.test           (İş Veren Abone: Pro, 2 normal + 1 günlük ilan, 1 bekleyen başvuru + bildirim)
 * - isveren_abonesiz@kikapp.test  (İş Veren Abonesiz)
 * - kampanya@kikapp.test          (Kampanyacı: Tatlı Park, %15 kampanya, kota 1/3)
 *
 * Kullanım:
 *   GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json \
 *     node firebase/seed/seed_demo_data.mjs
 */

function utcMonthKey(date = new Date()) {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, '0');
  return `${y}${m}`;
}

async function ensureVerifiedAuthUser(auth, { email, password, displayName }) {
  try {
    const existing = await auth.getUserByEmail(email);
    await auth.updateUser(existing.uid, {
      password,
      displayName,
      emailVerified: true,
    });
    return existing.uid;
  } catch (err) {
    if (err?.code !== 'auth/user-not-found') throw err;
    const created = await auth.createUser({
      email,
      password,
      displayName,
      emailVerified: true,
    });
    return created.uid;
  }
}

async function main() {
  const { initializeApp, getApps, applicationDefault } = await import(
    'firebase-admin/app'
  );
  const { getAuth } = await import('firebase-admin/auth');
  const { getFirestore } = await import('firebase-admin/firestore');

  const app = getApps().length
    ? getApps()[0]
    : initializeApp({ credential: applicationDefault() });

  const auth = getAuth(app);
  const db = getFirestore(app);
  const setDoc = (path, data) => db.doc(path).set(data, { merge: false });

  const now = new Date();
  const oneHourAgo = new Date(now.getTime() - 60 * 60 * 1000);
  const twoHoursAgo = new Date(now.getTime() - 2 * 60 * 60 * 1000);
  const in20Days = new Date(now.getTime() + 20 * 24 * 60 * 60 * 1000);
  const in30Days = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);

  // 1. 4 demo Auth kullanıcısı (emailVerified: true)
  const seekerUid = await ensureVerifiedAuthUser(auth, {
    email: 'isarayan@kikapp.test',
    password: '12345678',
    displayName: 'Ayşe Demir',
  });
  const empSubUid = await ensureVerifiedAuthUser(auth, {
    email: 'isveren@kikapp.test',
    password: '12345678',
    displayName: 'Mehmet Kaya',
  });
  const empUnsubUid = await ensureVerifiedAuthUser(auth, {
    email: 'isveren_abonesiz@kikapp.test',
    password: '12345678',
    displayName: 'Hasan Yılmaz',
  });
  const partnerUid = await ensureVerifiedAuthUser(auth, {
    email: 'kampanya@kikapp.test',
    password: '12345678',
    displayName: 'Selin Aksoy',
  });

  // 2. users/{uid} dokümanları
  await setDoc(`users/${seekerUid}`, {
    role: 'jobSeeker',
    fullName: 'Ayşe Demir',
    email: 'isarayan@kikapp.test',
    phone: '05321112233',
    professions: ['yazilim_gelistirici', 'kurye_lojistik'],
    subProfessions: ['yazilim_gelistirici.mobil'],
    interestKeys: ['yazilim_gelistirici.mobil', 'kurye_lojistik'],
    consentListing: {
      accepted: true,
      acceptedAt: now,
      version: 'v1.0-mvp',
    },
    notificationsEnabled: true,
    createdAt: twoHoursAgo,
    updatedAt: now,
  });

  await setDoc(`users/${empSubUid}`, {
    role: 'employer',
    fullName: 'Mehmet Kaya',
    email: 'isveren@kikapp.test',
    companyTitle: 'Kaya Teknoloji A.Ş.',
    contactInfo: '05334445566',
    isSubscribed: true,
    subscriptionPlan: 'pro_monthly',
    subscriptionEnd: in30Days,
    notificationsEnabled: true,
    createdAt: twoHoursAgo,
    updatedAt: now,
  });

  await setDoc(`users/${empUnsubUid}`, {
    role: 'employer',
    fullName: 'Hasan Yılmaz',
    email: 'isveren_abonesiz@kikapp.test',
    companyTitle: 'Yılmaz İnşaat Ltd.',
    contactInfo: '05357778899',
    isSubscribed: false,
    notificationsEnabled: true,
    createdAt: twoHoursAgo,
    updatedAt: now,
  });

  await setDoc(`users/${partnerUid}`, {
    role: 'campaignPartner',
    fullName: 'Selin Aksoy',
    email: 'kampanya@kikapp.test',
    companyName: 'Tatlı Park',
    notificationsEnabled: true,
    createdAt: twoHoursAgo,
    updatedAt: now,
  });

  // 3. İş Arayan CV dokümanı
  const cvData = {
    ad: 'Ayşe',
    soyad: 'Demir',
    telefon: '05321112233',
    mail: 'isarayan@kikapp.test',
    updatedAt: now,
    son3Is: [
      {
        profession: 'yazilim_gelistirici',
        subProfession: 'yazilim_gelistirici.mobil',
        company: 'KİK Teknoloji A.Ş.',
        startDate: '2022-03-01',
        endDate: '2024-06-15',
        isCurrent: false,
        duration: '01.03.2022 - 15.06.2024 (2 yıl 3 ay)',
        skills: 'Flutter, Dart, Firebase, Git',
      },
    ],
  };
  await setDoc(`cvs/${seekerUid}`, cvData);

  // 4. Abone İş Veren: 2 normal açık ilan + 1 günlük açık ilan
  await setDoc('jobs/demo_job_1', {
    ownerUid: empSubUid,
    title: 'Kıdemli Flutter Geliştirici',
    subtitle: 'Mobil ürün ekibimizde tam zamanlı çalışma',
    description:
      'Flutter ve Firebase ile ölçeklenebilir mobil uygulamalar geliştirecek takım arkadaşı arıyoruz.',
    salaryRange: '₺55.000 - ₺75.000',
    profession: 'yazilim_gelistirici',
    subProfession: 'yazilim_gelistirici.mobil',
    tags: ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
    jobType: 'fullTime',
    requiresSkills: true,
    requiredSkills: 'Flutter, Dart, Bloc, Firebase',
    status: 'open',
    createdAt: twoHoursAgo,
    updatedAt: twoHoursAgo,
  });

  await setDoc('jobs/demo_job_2', {
    ownerUid: empSubUid,
    title: 'Hafta Sonu Moto Kurye',
    subtitle: 'Avrupa yakası paket dağıtımı',
    description:
      'Cumartesi ve Pazar günleri esnek saatlerle paket teslimatı yapacak kurye arıyoruz.',
    salaryRange: '₺25.000 - ₺32.000',
    profession: 'kurye_lojistik',
    subProfession: 'kurye_lojistik.moto_kurye',
    tags: ['kurye_lojistik', 'kurye_lojistik.moto_kurye'],
    jobType: 'partTime',
    requiresSkills: false,
    requiredSkills: '',
    status: 'open',
    createdAt: oneHourAgo,
    updatedAt: oneHourAgo,
  });

  await setDoc('dailyJobs/demo_daily_1', {
    ownerUid: empSubUid,
    title: 'Günlük Evrak Teslimatı',
    profession: 'kurye_lojistik',
    subProfession: 'kurye_lojistik.moto_kurye',
    tags: ['kurye_lojistik', 'kurye_lojistik.moto_kurye'],
    dailyBudget: 1800,
    location: 'Kadıköy, İstanbul',
    timeRange: '09:00 - 17:00',
    requirements: ['Kendi motoru', 'A2 ehliyet', 'Kask'],
    requiresSkills: false,
    requiredSkills: '',
    status: 'open',
    createdAt: oneHourAgo,
    updatedAt: oneHourAgo,
  });

  // 5. 1 bekleyen başvuru + iş verene okunmamış bildirim
  await setDoc(`applications/demo_job_1_${seekerUid}`, {
    jobId: 'demo_job_1',
    jobType: 'normal',
    applicantUid: seekerUid,
    employerUid: empSubUid,
    jobTitle: 'Kıdemli Flutter Geliştirici',
    applicantName: 'Ayşe Demir',
    cvSnapshot: cvData,
    status: 'pending',
    employerMessage: '',
    createdAt: oneHourAgo,
    shareConsentAt: oneHourAgo,
  });

  await setDoc('notifications/demo_notif_1', {
    toUid: empSubUid,
    title: 'Yeni Başvuru',
    subtitle: 'Kıdemli Flutter Geliştirici',
    message: 'Ayşe Demir ilanına başvurdu. Başvuranlar ekranından inceleyebilirsin.',
    createdAt: oneHourAgo,
    read: false,
  });

  // 6. Kampanyacı: Tatlı Park, 1 aktif kampanya (%15), aylık kota 1 / 3
  await setDoc('campaigns/demo_campaign_1', {
    ownerUid: partnerUid,
    companyName: 'Tatlı Park',
    product: 'Tüm tatlı ve kahvelerde',
    discountPercent: 15,
    endDate: in20Days,
    createdAt: oneHourAgo,
  });

  const monthKey = utcMonthKey(now);
  await setDoc(`campaignQuota/${partnerUid}_${monthKey}`, {
    count: 1,
  });

  console.log('[OK] Canlı Cloud Firebase demo hesapları ve hazır veriler yüklendi:');
  console.log(`  - isarayan@kikapp.test          (uid: ${seekerUid}, emailVerified: true)`);
  console.log(`  - isveren@kikapp.test           (uid: ${empSubUid}, emailVerified: true)`);
  console.log(`  - isveren_abonesiz@kikapp.test  (uid: ${empUnsubUid}, emailVerified: true)`);
  console.log(`  - kampanya@kikapp.test          (uid: ${partnerUid}, emailVerified: true)`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
