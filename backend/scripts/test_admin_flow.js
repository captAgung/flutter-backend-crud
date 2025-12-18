const http = require('http');

function request(options, body) {
  return new Promise((resolve, reject) => {
    const req = http.request(options, (res) => {
      let buf = '';
      res.on('data', (d) => buf += d);
      res.on('end', () => {
        let json = null;
        try { json = JSON.parse(buf); } catch (e) { json = buf; }
        resolve({ status: res.statusCode, headers: res.headers, body: json });
      });
    });
    req.on('error', (e) => reject(e));
    if (body) req.write(JSON.stringify(body));
    req.end();
  });
}

(async () => {
  try {
    const base = { hostname: '127.0.0.1', port: 3000 };

    console.log('Login as admin...');
    const loginRes = await request({ ...base, path: '/api/auth/login', method: 'POST', headers: { 'Content-Type': 'application/json' }}, { email: 'admin@foodia.local', password: 'admin123' });
    console.log('Login:', loginRes.status, loginRes.body);
    if (loginRes.status !== 200) return console.error('Admin login failed');
    const token = loginRes.body.token;

    console.log('Get admin profile...');
    const profileRes = await request({ ...base, path: '/api/admin/profile', method: 'GET', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` }});
    console.log('Admin profile:', profileRes.status, profileRes.body);

    console.log('List users...');
    const usersRes = await request({ ...base, path: '/api/admin/users', method: 'GET', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` }});
    console.log('Users list:', usersRes.status, (Array.isArray(usersRes.body) ? usersRes.body.length : usersRes.body));

    console.log('Create a test customer...');
    const createRes = await request({ ...base, path: '/api/admin/users', method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` }}, { name: 'Test User', email: 'testuser@example.local', password: 'secret123', role: 'customer' });
    console.log('Create user:', createRes.status, createRes.body);
    if (createRes.status !== 201) return console.error('Failed to create user');
    const userId = createRes.body.id;

    console.log('Update test user...');
    const updateRes = await request({ ...base, path: `/api/admin/users/${userId}`, method: 'PUT', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` }}, { name: 'Test User Updated', email: 'testuser2@example.local', role: 'customer' });
    console.log('Update user:', updateRes.status, updateRes.body);

    console.log('Delete test user...');
    const deleteRes = await request({ ...base, path: `/api/admin/users/${userId}`, method: 'DELETE', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` }});
    console.log('Delete user:', deleteRes.status, deleteRes.body);

    console.log('Admin try to access customer profile route (should be forbidden)...');
    const adminToUserProfile = await request({ ...base, path: '/api/users/profile', method: 'GET', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` }});
    console.log('/api/users/profile as admin:', adminToUserProfile.status, adminToUserProfile.body);

    console.log('Register a customer (via auth) and try to access admin routes (should be forbidden)...');
    const regRes = await request({ ...base, path: '/api/auth/register', method: 'POST', headers: { 'Content-Type': 'application/json' }}, { name: 'CustomerTester', email: 'custtester@example.local', password: 'pw12345', role: 'customer' });
    console.log('Register:', regRes.status, regRes.body);
    if (regRes.status !== 201) return console.error('Customer registration failed');

    const loginCust = await request({ ...base, path: '/api/auth/login', method: 'POST', headers: { 'Content-Type': 'application/json' }}, { email: 'custtester@example.local', password: 'pw12345' });
    const custToken = loginCust.body.token;
    console.log('Customer login:', loginCust.status);

    const custTryAdmin = await request({ ...base, path: '/api/admin/users', method: 'GET', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${custToken}` }});
    console.log('Customer try admin list:', custTryAdmin.status, custTryAdmin.body);

    console.log('Done admin flow');
  } catch (e) {
    console.error('Error in admin flow', e);
  }
})();
