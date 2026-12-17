# GoMingle server

The backend for the GoMingle Admin Panel and Partner Portal: a NestJS modular
monolith on PostgreSQL.

| | |
|---|---|
| Language | TypeScript 5.9 on Node.js 20+ |
| Framework | NestJS 11 (Express) |
| Database | PostgreSQL 17, through Drizzle ORM |
| Payments | Safepay (authorize → capture → release), with a built-in simulator |
| Tests | Vitest: contract scenarios (about 1,000 checked answers) and feature suites, 82 tests in all |

## Run it

```
npm install
npm start
```

That is all. With no `DATABASE_URL`, the server starts its own PostgreSQL and
keeps its files in `./data`; nothing has to be installed. The first start
creates the tables and two accounts:

| Portal | Email | Password |
|---|---|---|
| Admin Panel | admin@gomingle.com | Admin@123 |
| Partner Portal | partner@gomingle.com | Partner@123 |

plus the four starter catalogues (amenities, interests, topics, preference
questions). Nothing else is pre-filled.

The portals point at it with:

```
Admin Panel     VITE_API_BASE_URL=http://localhost:4000/admin
Partner Portal  VITE_API_BASE_URL=http://localhost:4000/partner
```

One-time codes (password reset, partner sign-up) are printed in this server's
console; `123456` is also accepted while `DEMO_OTP` is left at its default.
A code stops working after 5 wrong guesses, and one address can be sent at most
5 codes every 15 minutes (`429 ERR_TOO_MANY_REQUESTS` after that).

`npm run dev` compiles and restarts the server on every change (Nest's
dependency injection needs the compiler's decorator metadata, so the server
always runs from `dist/`).

## Settings

Copy `.env.example` to `.env`. Everything is optional.

- `DATABASE_URL`: use your own PostgreSQL or AWS RDS instead of the built-in one.
- `SAFEPAY_API_KEY`, `SAFEPAY_SECRET_KEY`, `SAFEPAY_ENV`: with both keys set the
  server talks to Safepay (sandbox or production); without them it uses the simulator.
- `JWT_SECRET`: set it so sign-ins survive a restart.
- `PLATFORM_FEE_PCT`: GoMingle's share of a booking (default 10).
- Email (see *Email* below): `MAILTRAP_API_TOKEN` + `MAILTRAP_INBOX_ID`, or
  `SMTP_HOST`/`SMTP_PORT`/`SMTP_USER`/`SMTP_PASS`; `MAIL_FROM_EMAIL`, `MAIL_FROM_NAME`;
  `ADMIN_PORTAL_URL`, `PARTNER_PORTAL_URL` for links in emails.
- `GOOGLE_CLIENT_ID`: turns on Google sign-in for partners and Minglers. For the
  Mingler app, the API's own address (`https://gomingle-api.vercel.app`) must be
  an *Authorised JavaScript origin* of that OAuth client in Google Cloud.
- `DEMO_OTP`: a fixed code accepted alongside the real one. Defaults to `123456`
  while no email provider is set, and is off once one is (set it to force one).

## Email

Every email is a template in `src/shared/email/catalog.ts` (default wording and
placeholders) that admins can edit under **Configure → Email Templates**. Sending
goes through `MailService.send(key, recipient, values)`, which fills the stored
template, delivers it and writes a row to `email_log` (Sent, Failed, Not
delivered, Switched off). A failed send never blocks the action that caused it.

| Provider | Settings | What happens |
|---|---|---|
| Mailtrap test inbox (online now) | `MAILTRAP_API_TOKEN`, `MAILTRAP_INBOX_ID` | Emails land in Mailtrap → Sandboxes, not in real inboxes |
| Mailtrap live sending | `MAILTRAP_API_TOKEN` only | Real delivery; needs a verified domain in Mailtrap |
| SMTP (Brevo, Amazon SES, …) | `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` | Real delivery through that provider |
| None (local default) | — | The email is printed in the server window |

Emails sent today: partner sign-up code, partner and admin password-reset codes,
team member added, admin user added, new restaurant application (to admins who
can approve), restaurant approved / declined / suspended / reactivated, payout
released. Code emails cannot be switched off.

## Google sign-in (Partner Portal)

`POST /partner/api/v1/partner/auth/google` takes the ID token Google Identity
Services gives the portal and which button was used
(`{ credential, intent: "signin" | "signup" }`). It checks Google's signature,
the `GOOGLE_CLIENT_ID` audience, issuer, expiry and that the email is verified.

- A partner with that email is signed in to their own restaurant.
- An email a restaurant names as its **owner email** joins that restaurant.
- Any other email gets a new account and a Draft restaurant (route
  `PROFILE_SETUP`), but only from the sign-up button. The sign-in button answers
  `404 GOOGLE_NO_ACCOUNT` with the email, so picking the wrong Google account
  never opens a second, empty restaurant.
- Admin emails cannot become partners.

## Mingler app API (`/mingler/api/v1`)

The Flutter app's API. Mingler tokens carry their own audience
(`gomingle-mingler`), so they never open the portals. Answers are
`{ success, data }`; errors are `{ success: false, error: { code, message } }`.

**Sign-up and sign-in (no password).** The Mingler gives a mobile number or an
email; one six-digit code goes to every channel of the account (phone and email),
so whichever they type, the same code works. A sign-up may add an email to the
number and gets the same code there too.

| Route | |
|---|---|
| `POST auth/code` `{ phone \| email, intent: signup \| signin, alsoEmail? }` | Sends the code. `404 ERR_NO_ACCOUNT` on sign-in for an unknown contact, `409 ERR_ALREADY_REGISTERED` on sign-up for a known one, `403 ERR_ACCOUNT_SUSPENDED` with the reason. 5 codes per 15 minutes; a code lasts 10 minutes. |
| `POST auth/verify` `{ phone \| email, intent, code }` | An existing Mingler gets tokens; a new contact gets a 30-minute `signupToken` |
| `POST auth/register` `{ signupToken, fullName, dateOfBirth, gender, interestIds, … }` | Creates the account from the onboarding answers (at least 3 interests, no upper limit) |
| `GET auth/google?state=…` | The "Continue with Google" page the app opens in the phone's browser |
| `POST auth/google/complete` `{ state, credential }` | That page hands over Google's ID token; the result waits in `google_handoffs` for 5 minutes |
| `POST auth/google/claim` `{ state }` | The app collects it: tokens, or a `signupToken` with the email verified and `suggestedName`. `404 GOOGLE_PENDING` until then |
| `POST auth/google` `{ credential }` | The same for an ID token the app obtained itself |
| `POST auth/refresh`, `POST auth/logout` | Token refresh and sign-out |
| `GET places/reverse?lat=&lng=` | The address at a point from OpenStreetMap (Nominatim, no key): `label` ("Phase 8, Karachi"), `fullAddress`, `areaDistrict`, `city`. Cached per ~10 m; `503 PLACE_LOOKUP_UNAVAILABLE` when OpenStreetMap does not answer |
| `GET catalog` | Interests (managed in the Admin Panel), interest limits, restrictions, cuisines, amenities, preference questions |
| `GET` / `PATCH me`, `PUT` / `DELETE me/photo` | The Mingler's profile; the photo is JPEG, PNG or WebP up to 5 MB, sent as raw bytes |
| `GET tables` | Open interest tables (`when=today\|week\|month\|all`, `interestIds`, `q`, `lat`/`lng`, `radiusKm`, `sort=distance`); invite-only tables are left out |
| `GET restaurants`, `GET restaurants/map`, `GET restaurants/:id` | Restaurant list (by distance when a location is given), map pins inside a box, and the full restaurant page with its next 7 days of tables |

Phone codes are not sent by SMS yet: they are logged (Vercel → Logs, search
`[sms]`) and recorded in `sms_log`. Email codes go through the normal email
templates (`mingler_sign_in_code`). Migrations `0023` (Mingler accounts with
phone or email) and `0024` (`google_handoffs`) belong to the app.

## One email, one restaurant

A partner login belongs to one restaurant. `OwnerAccessService`
(`src/shared/accounts/owner-access.service.ts`) keeps a person on the restaurant
that is already theirs:

- Someone who proves they hold a restaurant's owner email (Google, or the
  emailed sign-up code) joins that restaurant; the first login stays the owner
  login. Only restaurants GoMingle knows count (sent for approval at least once,
  or created by an admin). An email that is the owner of several restaurants is
  refused with `409 ERR_OWNER_OF_SEVERAL`.
- On every sign-in, a login that only holds an untouched Draft is moved to the
  restaurant that names its email as owner.

## Restaurant profiles created by GoMingle

Admin Panel → Restaurants → **Add restaurant**.

| Route (under `/admin/api/v1/restaurants`) | What it does |
|---|---|
| `POST /` | Creates a Draft profile from `name`, `ownerName`, `ownerEmail` and optional `ownerPhone`, with a passwordless owner login, and emails the owner (`partner_restaurant_invite`) |
| `GET /invited` | Profiles still with their owners |
| `POST /invited/:id/resend` | Sends the email again |
| `DELETE /invited/:id` | Cancels a profile that was not sent for approval |
| `GET /:id/logins` | Who can sign in to a restaurant, and how (password, Google, not yet) |
| `POST /:id/logins` | Gives an email access (`fullName`, `email`); the owner login when the restaurant has none |

The owner signs up with that email (the emailed code, then a password) or
continues with Google, completes the profile and sends it for approval through
the usual queue. An email that already signs in to a restaurant is refused
(`409 ERR_EMAIL_HAS_RESTAURANT`); one that only holds an untouched Draft is
moved.

`npm run reset-data` deletes the built-in database (stop the server first).

## Bookings and payments

- One booking policy for every restaurant: a Mingler pays the full amount for
  every seat when booking, and the payment is held in Safepay escrow (one
  escrow entry per seat). There is no no-show penalty.
- **24 hours before** the start the table is decided. It needs at least **3
  paid seats** (whatever its size, 4 to 8); with fewer it is cancelled and every
  Mingler is refunded in full. Otherwise its paid bookings are **confirmed**:
  until then a booking can be cancelled for a full refund, after it it can't.
  Bookings still unpaid at that point are cancelled.
- **4 hours before** the start the table **closes**: it is marked completed,
  booking stops, and its paid bookings are completed.
- Checked every 15 minutes (on Vercel, on incoming requests). The rules are in
  `BOOKING_POLICY` (`src/shared/bookings/bookings.service.ts`) and listed on
  the Admin Panel's Timer settings page.
- For the Mingler App (later): a table that has closed leaves the discovery
  feed and stays visible only to the Minglers who booked it.
- Payouts are released by hand from the Admin Panel (Finances → Payouts →
  Release payout), per restaurant, **monthly or every 15 days**
  (1st–15th, 16th–end of month): every payment in escrow for events in that
  period that already took place goes out as one payout, less the category's
  commission.
- Until the Mingler app exists, bookings are made from the Admin Panel:
  Finances → Payouts → Create a test booking → choose an interest table
  and a Mingler added under Minglers.
- A refund the gateway refuses is listed under Finances → Payouts →
  Failed refunds, where it can be retried or closed with a note.
- All table dates and times are **Pakistan time (UTC+05:00)**. A table can't be
  published with a start that has passed in Pakistan, and takes no bookings
  once it has started.
- Cancelling a table cancels all its bookings, confirmed ones included, and
  refunds every Mingler in full.
- A table without bookings can be deleted; one with bookings must be cancelled.

The card step (until the Mingler app does it) is done by an admin on
Finances → Payouts, on a hold that says "Awaiting payment":

- **With Safepay keys set:** **Pay on Safepay** opens Safepay's own checkout
  page. Pay there with a Safepay sandbox test card; the payment is recorded at
  Safepay and the holds are placed when you come back (or press **Check
  payment**). The simulated test card is refused in this mode.
- **Without keys:** **Add test card** (`4111 1111 1111 1111`) approves the hold
  in the built-in simulator; nothing reaches Safepay.

## Acting on a restaurant's behalf (super admins)

An admin token plus the header `X-GoMingle-Restaurant: <restaurant id>` on any
`/partner/api/v1/partner/restaurant/**` route lets a super admin (or a role with
the Restaurants permission) make the change as that restaurant's owner would:
the same validation and rules apply. `ActAsAuditInterceptor` writes each change
to the change log under Restaurants, naming the item ("Removed table: Rooftop
(on the restaurant's behalf)"). Archive and restore are admin routes
(`POST /admin/api/v1/restaurants/:id/archive` with a reason, `/restore`).

## Admin security: two-step sign-in and sessions

- **Two-step sign-in** (`src/auth/totp.ts`): RFC 6238 codes from an authenticator
  app, ±1 step of clock drift. A code works once (`admin_users.totp_last_step`).
  Secrets are sealed with AES-256-GCM using a key derived from `JWT_SECRET`, so
  changing `JWT_SECRET` also turns everyone's two-step sign-in off until they set
  it up again. Ten backup codes are stored as SHA-256 hashes and each works once.
- **Sign-in:** `POST /admin/api/v1/auth/login` answers `{ mfaRequired, mfaToken }`
  when two-step is on; `POST auth/login/verify { mfaToken, code }` returns the
  tokens. Wrong codes count towards the same 5-attempt lock as passwords.
- **Sessions** (`admin_sessions`): every sign-in is one. Access tokens carry its
  id (`sid`). A signed-out session fails at once with `ERR_SESSION_REVOKED`, and
  its refresh token is gone. Logging out signs out this device only; changing a
  password, suspending or deleting a user signs out every device.
- **Routes** under `/admin/api/v1/security`: overview, `two-step/setup|enable|disable|backup-codes`,
  `sessions` (list, `DELETE :id`, `sign-out-others`) and `PUT policy`. These sit
  outside `AdminGuard`'s two-step rule, so an admin who must set it up can.
- **Policy:** a super admin can require two-step sign-in for every admin
  (`settings.admin-security`). Until an admin turns it on, every admin route
  answers `403 ERR_TWO_STEP_REQUIRED`. `POST /admin/api/v1/users/:id/reset-two-step`
  turns it off for someone who lost their phone.

## On Vercel

`api/index.js` is the Vercel function; it loads `dist/serverless.js`, built from
`src/serverless.ts`. `vercel.json` builds with `npm run build` and sends every
path to that function.

On a cold start it:
1. Opens the direct database connection (`DATABASE_URL_UNPOOLED`) and takes an
   advisory lock, so two starts never migrate at once. A lock left behind by a
   frozen instance is cleared after 20 s.
2. Applies migrations and first-run data.
3. Serves requests over the pooled connection (`DATABASE_URL`).

Extra settings used online: `SEED_ADMIN_PASSWORD`, `SEED_PARTNER_PASSWORD`
(first passwords on a fresh database), `CORS_ORIGINS`, `PUBLIC_URL`, plus the
email and Google settings above.

## Layout

```
src/
  main.ts            start the database, run migrations, seed, listen
  app.module.ts      every controller and service
  config.ts          settings from the environment
  db/schema/         one file per area: the tables
  auth/              tokens, passwords, one-time codes
  admin/             Admin Panel routes   (/admin/api/...)
  partner/           Partner Portal routes (/partner/api/...)
  shared/            what both portals use: restaurants, review lifecycle,
                     interest tables, notifications, escrow, change log
  seed/              first-run accounts and starter catalogues
drizzle/             SQL migrations (generated: npm run db:generate)
test/parity/         contract scenarios
test/snapshots/      the answers each scenario is held to
```

Both portals read and write the same rows: a restaurant is one record that the
partner edits and the admin reviews, so nothing is copied between them.

## Tests

```
npm test          # all contract scenarios and feature suites
npm run typecheck
```

`test/features/` holds suites that test behaviour directly: email templates and
delivery, Google sign-in, the one-time code limits, the Mingler app (sign-up
and sign-in, Continue with Google, discovery), owner access (Google
sign-in edge cases, admin-created profiles), insights, the last-seat race,
super-admin changes on a restaurant's behalf, and two-step sign-in and sessions. The browser-level
end-to-end suite for both portals is in `Development/E2E`.

Each scenario plays a full story through the HTTP API (for example: partner
fills the profile, submits, admin declines, partner resubmits, admin approves,
suspends, reactivates) and compares every answer with `test/snapshots`.
After an intended change to an answer, run `GM_UPDATE_SNAPSHOTS=1 npm test`
and review the snapshot diff.

## Not built yet

- Bookings, reviews and per-booking finance rows will be written by the Mingler
  app from Sprint 7 (joining a table) and Sprint 8 (payment). Until then those
  screens fill only from the Admin Panel's test bookings. Minglers who sign up
  in the app already appear under **Minglers**.
- Phone codes are logged, not sent by SMS.
- Files (photos, documents, menu PDF) are stored in the database; they move to
  S3 at go-live.
- The admin finance export returns a placeholder link, and the webhook
  "send test" records a delivery without posting to the endpoint.
