process.env.NODE_ENV = 'test';
process.env.JWT_ACCESS_SECRET = 'test_access_secret_key_that_is_very_long_and_random_12345';
process.env.JWT_REFRESH_SECRET = 'test_refresh_secret_key_that_is_very_long_and_random_67890';
process.env.JWT_ACCESS_EXPIRES_IN = '15m';
process.env.JWT_REFRESH_EXPIRES_IN = '7d';
