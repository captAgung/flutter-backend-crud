Backend Structure:
├── /api
│   ├── /auth (login, register, forgot password, OTP)
│   ├── /users (CRUD users, profile management)
│   ├── /products (CRUD products)
│   └── /admin (user management)

3.1 Alur Login/Registrasi

Flow Diagram:

Splash Screen → Onboarding → Continue As (Role Selection) 
→ Login Screen → Home Screen (role-based)


Forgot Password Screen → Send OTP → OTP Verify Screen 
→ Reset Password Screen → Auto Login → Home