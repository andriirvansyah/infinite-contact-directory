const request = require('supertest');
const createApp = require('../src/app');
const User = require('../src/models/User');
const { setupTestDb, clearTestDb, teardownTestDb } = require('./testDb');

const app = createApp();

describe('Authentication API', () => {
  beforeAll(async () => {
    await setupTestDb();
  });

  afterEach(async () => {
    await clearTestDb();
  });

  afterAll(async () => {
    await teardownTestDb();
  });

  const validUser = {
    name: 'Andri Irvansyah',
    email: 'andri@example.com',
    password: 'Password123',
  };

  test('POST /api/auth/register creates user, hashes password, and returns tokens', async () => {
    const res = await request(app).post('/api/auth/register').send(validUser);

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.data.user.email).toBe(validUser.email);
    expect(res.body.data.user.passwordHash).toBeUndefined();
    expect(res.body.data.user.refreshTokens).toBeUndefined();
    expect(res.body.data.accessToken).toBeTruthy();
    expect(res.body.data.refreshToken).toBeTruthy();

    // Verify password is hashed in MongoDB
    const stored = await User.findOne({ email: validUser.email }).select('+passwordHash');
    expect(stored.passwordHash).not.toBe(validUser.password);
    expect(stored.passwordHash.startsWith('$2')).toBe(true);
  });

  test('POST /api/auth/register rejects duplicate email and invalid input', async () => {
    await request(app).post('/api/auth/register').send(validUser);

    const dupRes = await request(app).post('/api/auth/register').send(validUser);
    expect(dupRes.status).toBe(409);
    expect(dupRes.body.success).toBe(false);

    const invalidRes = await request(app).post('/api/auth/register').send({
      name: 'A',
      email: 'not-an-email',
      password: '123',
    });
    expect(invalidRes.status).toBe(400);
    expect(Array.isArray(invalidRes.body.errors)).toBe(true);
  });

  test('POST /api/auth/login succeeds with valid credentials and fails with wrong password', async () => {
    await request(app).post('/api/auth/register').send(validUser);

    const okRes = await request(app).post('/api/auth/login').send({
      email: validUser.email,
      password: validUser.password,
    });
    expect(okRes.status).toBe(200);
    expect(okRes.body.data.accessToken).toBeTruthy();
    expect(okRes.body.data.refreshToken).toBeTruthy();

    const wrongRes = await request(app).post('/api/auth/login').send({
      email: validUser.email,
      password: 'WrongPassword99',
    });
    expect(wrongRes.status).toBe(401);
    expect(wrongRes.body.success).toBe(false);
  });

  test('GET /api/auth/me requires valid JWT access token', async () => {
    const noTokenRes = await request(app).get('/api/auth/me');
    expect(noTokenRes.status).toBe(401);

    const badTokenRes = await request(app)
      .get('/api/auth/me')
      .set('Authorization', 'Bearer invalid.jwt.token');
    expect(badTokenRes.status).toBe(401);

    const regRes = await request(app).post('/api/auth/register').send(validUser);
    const meRes = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${regRes.body.data.accessToken}`);

    expect(meRes.status).toBe(200);
    expect(meRes.body.data.user.email).toBe(validUser.email);
    expect(meRes.body.data.stats.totalContacts).toBe(0);
  });

  test('POST /api/auth/refresh rotates refresh token and detects reuse', async () => {
    const regRes = await request(app).post('/api/auth/register').send(validUser);
    const oldRefresh = regRes.body.data.refreshToken;

    const refreshRes = await request(app)
      .post('/api/auth/refresh')
      .send({ refreshToken: oldRefresh });

    expect(refreshRes.status).toBe(200);
    const newRefresh = refreshRes.body.data.refreshToken;
    expect(newRefresh).toBeTruthy();
    expect(newRefresh).not.toBe(oldRefresh);

    // Reusing old token should be rejected
    const reuseRes = await request(app)
      .post('/api/auth/refresh')
      .send({ refreshToken: oldRefresh });
    expect(reuseRes.status).toBe(401);

    // After reuse detection, even the rotated token is invalidated for security
    const afterReuseRes = await request(app)
      .post('/api/auth/refresh')
      .send({ refreshToken: newRefresh });
    expect(afterReuseRes.status).toBe(401);
  });

  test('POST /api/auth/logout invalidates refresh token', async () => {
    const regRes = await request(app).post('/api/auth/register').send(validUser);
    const { accessToken, refreshToken } = regRes.body.data;

    const logoutRes = await request(app)
      .post('/api/auth/logout')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ refreshToken });

    expect(logoutRes.status).toBe(200);

    const refreshAfterLogout = await request(app)
      .post('/api/auth/refresh')
      .send({ refreshToken });
    expect(refreshAfterLogout.status).toBe(401);
  });
});
