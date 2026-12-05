KADAM VEGETABLES SUPPLIER — TWO-OWNER SECURE SUPABASE PACKAGE

FILES
- index.html: public customer website
- admin-dashboard.html: owner-only dashboard (English/Marathi)
- supabase-config.js: Project URL + anon/public key only
- supabase-setup.sql: secure database tables and two-owner allow-list security
- seed-products.sql: initial catalogue import

SECURITY DESIGN
- Exactly two owner accounts are authorised by an explicit private allow-list.
- Public visitors can read the product catalogue and submit orders/enquiries.
- Public visitors cannot change products, prices, or availability, or read orders/enquiries.
- Signed-in accounts not on the allow-list are denied dashboard access and database management.
- Owner allow-list table is in a private schema and cannot be read or edited by browser users.
- Never put the Supabase service_role/secret key in any HTML or JavaScript file.

SETUP ORDER
1. Supabase > Authentication > Settings: turn OFF public sign-ups.
2. Supabase > SQL Editor: run supabase-setup.sql. Do NOT run any older setup SQL from a previous package.
3. Authentication > Users > Add user: create the two owners only. Use strong, unique passwords.
4. Copy each owner's UUID from Authentication > Users. In SQL Editor run these statements, replacing the placeholders with the actual UUIDs:

   insert into private.owner_access (user_id) values
   ('PASTE_OWNER_1_USER_UUID_HERE'),
   ('PASTE_OWNER_2_USER_UUID_HERE');

   (Run only after replacing both placeholders. These must be the two actual auth.users UUIDs.)

5. Run seed-products.sql once to import the starting catalogue.
6. Project Settings > API: copy Project URL and anon/public key into supabase-config.js. Never use the service_role/secret key.
7. Keep index.html, admin-dashboard.html and supabase-config.js together when hosting. Publish index.html as the public website. Keep the dashboard URL unlisted and share it only with the two owners. An unlisted URL is not the security control; the database allow-list is.

TEST SECURITY BEFORE GOING LIVE
- Sign in as Owner 1: dashboard should open; price/stock changes should save.
- Sign in as Owner 2: dashboard should also open.
- Create a temporary third test user but DO NOT add its UUID to private.owner_access. That user must be rejected by the dashboard and must not be able to modify products or read orders/enquiries. Delete the test user afterwards.
- Test in a private/incognito browser while signed out: public catalogue should display; admin dashboard should show login; no management should be possible.

IMPORTANT LIMITATIONS
- Orders and enquiries currently continue through the existing WhatsApp flow. The tables and secure policies are ready, but the current website has not yet been wired to save WhatsApp submissions into those tables.
- Do not share owner passwords. Enable MFA for both owner accounts in Supabase Authentication if available for the project, and use a password manager.
- Public order/enquiry INSERT endpoints can still receive spam. Add CAPTCHA/rate-limiting and server-side validation before relying on them for high-volume traffic.
