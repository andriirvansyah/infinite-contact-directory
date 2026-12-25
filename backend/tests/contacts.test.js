const path = require('path');
const fs = require('fs');
const request = require('supertest');
const createApp = require('../src/app');
const { config } = require('../src/config/env');
const { setupTestDb, clearTestDb, teardownTestDb } = require('./testDb');

const app = createApp();

// Minimal valid 1x1 PNG buffer
const TINY_PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  'base64'
);

async function registerUser(name, email) {
  const res = await request(app).post('/api/auth/register').send({
    name,
    email,
    password: 'Password123',
  });
  return {
    user: res.body.data.user,
    accessToken: res.body.data.accessToken,
  };
}

describe('Contacts CRUD, Pagination, Search, Isolation & Upload API', () => {
  beforeAll(async () => {
    await setupTestDb();
  });

  afterEach(async () => {
    await clearTestDb();
  });

  afterAll(async () => {
    await teardownTestDb();
  });

  test('Rejects unauthenticated requests to all contact endpoints', async () => {
    const resList = await request(app).get('/api/contacts');
    const resSearch = await request(app).get('/api/contacts/search?q=budi');
    const resCreate = await request(app).post('/api/contacts').send({ fullName: 'Budi' });

    expect(resList.status).toBe(401);
    expect(resSearch.status).toBe(401);
    expect(resCreate.status).toBe(401);
  });

  test('Full CRUD lifecycle with photo upload and cleanup', async () => {
    const { accessToken } = await registerUser('User A', 'usera@example.com');

    // Create with multipart photo upload
    const createRes = await request(app)
      .post('/api/contacts')
      .set('Authorization', `Bearer ${accessToken}`)
      .field('fullName', 'Budi Santoso')
      .field('phoneNumber', '+6281234567890')
      .field('whatsappNumber', '081234567890')
      .field('instagram', '@budisantoso')
      .field('facebook', 'budisantoso.id')
      .field('tiktok', '@budi.tt')
      .field('telegram', '@budi_tg')
      .field('email', 'budi@example.com')
      .field('address', 'Jl. Sudirman No. 1, Jakarta')
      .field('notes', 'Teman kantor lama')
      .attach('photo', TINY_PNG, { filename: 'avatar.png', contentType: 'image/png' });

    expect(createRes.status).toBe(201);
    const contactId = createRes.body.data.id;
    const uploadedPath = createRes.body.data.photoUrl;
    expect(uploadedPath).toMatch(/^\/uploads\/.+\.png$/);

    const diskPath = path.resolve(config.upload.dir, path.basename(uploadedPath));
    expect(fs.existsSync(diskPath)).toBe(true);

    // Get by ID
    const getRes = await request(app)
      .get(`/api/contacts/${contactId}`)
      .set('Authorization', `Bearer ${accessToken}`);
    expect(getRes.status).toBe(200);
    expect(getRes.body.data.fullName).toBe('Budi Santoso');
    expect(getRes.body.data.instagram).toBe('@budisantoso');

    // Update
    const updateRes = await request(app)
      .put(`/api/contacts/${contactId}`)
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        fullName: 'Budi Santoso Updated',
        notes: 'Partner proyek baru',
      });
    expect(updateRes.status).toBe(200);
    expect(updateRes.body.data.fullName).toBe('Budi Santoso Updated');
    expect(updateRes.body.data.notes).toBe('Partner proyek baru');
    expect(updateRes.body.data.photoUrl).toBe(uploadedPath);

    // Delete (should also delete local uploaded file)
    const delRes = await request(app)
      .delete(`/api/contacts/${contactId}`)
      .set('Authorization', `Bearer ${accessToken}`);
    expect(delRes.status).toBe(200);
    expect(fs.existsSync(diskPath)).toBe(false);

    // Verify deleted
    const getAfterDel = await request(app)
      .get(`/api/contacts/${contactId}`)
      .set('Authorization', `Bearer ${accessToken}`);
    expect(getAfterDel.status).toBe(404);
  });

  test('Strictly isolates contacts between different users', async () => {
    const userA = await registerUser('Alice', 'alice@example.com');
    const userB = await registerUser('Bob', 'bob@example.com');

    const createRes = await request(app)
      .post('/api/contacts')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ fullName: 'Kontak Rahasia Alice', phoneNumber: '08111111111' });
    const aliceContactId = createRes.body.data.id;

    // Bob cannot list Alice's contacts
    const bobList = await request(app)
      .get('/api/contacts')
      .set('Authorization', `Bearer ${userB.accessToken}`);
    expect(bobList.status).toBe(200);
    expect(bobList.body.data).toHaveLength(0);

    // Bob cannot read, update, search, or delete Alice's contact
    const bobGet = await request(app)
      .get(`/api/contacts/${aliceContactId}`)
      .set('Authorization', `Bearer ${userB.accessToken}`);
    expect(bobGet.status).toBe(404);

    const bobPut = await request(app)
      .put(`/api/contacts/${aliceContactId}`)
      .set('Authorization', `Bearer ${userB.accessToken}`)
      .send({ fullName: 'Hacked' });
    expect(bobPut.status).toBe(404);

    const bobSearch = await request(app)
      .get('/api/contacts/search?q=Rahasia')
      .set('Authorization', `Bearer ${userB.accessToken}`);
    expect(bobSearch.status).toBe(200);
    expect(bobSearch.body.data).toHaveLength(0);

    const bobDelete = await request(app)
      .delete(`/api/contacts/${aliceContactId}`)
      .set('Authorization', `Bearer ${userB.accessToken}`);
    expect(bobDelete.status).toBe(404);
  });

  test('Pagination returns deterministic non-overlapping pages without duplicates', async () => {
    const { accessToken } = await registerUser('Paginator', 'page@example.com');

    // Insert 125 contacts quickly
    const batch = Array.from({ length: 125 }, (_, i) =>
      request(app)
        .post('/api/contacts')
        .set('Authorization', `Bearer ${accessToken}`)
        .send({
          fullName: `Kontak ${String(i + 1).padStart(3, '0')}`,
          phoneNumber: `08120000${String(i + 1).padStart(4, '0')}`,
        })
    );
    await Promise.all(batch);

    const p1 = await request(app)
      .get('/api/contacts?page=1&limit=50')
      .set('Authorization', `Bearer ${accessToken}`);
    const p2 = await request(app)
      .get('/api/contacts?page=2&limit=50')
      .set('Authorization', `Bearer ${accessToken}`);
    const p3 = await request(app)
      .get('/api/contacts?page=3&limit=50')
      .set('Authorization', `Bearer ${accessToken}`);

    expect(p1.body.data).toHaveLength(50);
    expect(p1.body.meta.total).toBe(125);
    expect(p1.body.meta.totalPages).toBe(3);
    expect(p1.body.meta.hasNextPage).toBe(true);

    expect(p2.body.data).toHaveLength(50);
    expect(p2.body.meta.hasNextPage).toBe(true);
    expect(p2.body.meta.hasPrevPage).toBe(true);

    expect(p3.body.data).toHaveLength(25);
    expect(p3.body.meta.hasNextPage).toBe(false);

    const allIds = [...p1.body.data, ...p2.body.data, ...p3.body.data].map((c) => c.id);
    const uniqueIds = new Set(allIds);
    expect(allIds).toHaveLength(125);
    expect(uniqueIds.size).toBe(125);
  });

  test('Search matches name, phone, WhatsApp, and safely escapes regex characters', async () => {
    const { accessToken } = await registerUser('Searcher', 'search@example.com');

    await request(app)
      .post('/api/contacts')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ fullName: 'Citra Lestari', phoneNumber: '08123456789' });
    await request(app)
      .post('/api/contacts')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ fullName: 'Dewi Anggraini', whatsappNumber: '+628987654321' });
    await request(app)
      .post('/api/contacts')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ fullName: 'Eko (VIP)', phoneNumber: '08555555555' });

    const byName = await request(app)
      .get('/api/contacts/search?q=citra')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(byName.status).toBe(200);
    expect(byName.body.data).toHaveLength(1);
    expect(byName.body.data[0].fullName).toBe('Citra Lestari');

    const byPhone = await request(app)
      .get('/api/contacts/search?q=898765')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(byPhone.status).toBe(200);
    expect(byPhone.body.data).toHaveLength(1);
    expect(byPhone.body.data[0].fullName).toBe('Dewi Anggraini');

    const byRegexChar = await request(app)
      .get('/api/contacts/search?q=' + encodeURIComponent('(VIP)'))
      .set('Authorization', `Bearer ${accessToken}`);
    expect(byRegexChar.status).toBe(200);
    expect(byRegexChar.body.data).toHaveLength(1);
    expect(byRegexChar.body.data[0].fullName).toBe('Eko (VIP)');
  });
});
