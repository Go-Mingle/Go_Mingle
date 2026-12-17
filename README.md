# GoMingle

**Social Dining & Restaurant Booking Platform**
*Discover restaurants. Secure tables. Create memories.*

![Program](https://img.shields.io/badge/Program-NUCES%20MS%20Practicum-1f6feb)
![Phase](https://img.shields.io/badge/Phase-Development-brightgreen)
![Products](https://img.shields.io/badge/Products-3-informational)
![User%20Stories](https://img.shields.io/badge/User%20Stories-51-success)

---

## Table of contents

- [Overview](#overview)
- [Team](#team)
- [Problem Statement](#problem-statement)
- [Core Flow](#core-flow)
- [Products](#products)
- [Technology Stack](#technology-stack)
- [Delivery Plan](#delivery-plan)
- [Scope Estimate](#scope-estimate)
- [Live Environment](#live-environment)
- [Repository Structure](#repository-structure)
- [Practicum Artifacts](#practicum-artifacts)
- [Documentation Index](#documentation-index)
- [Key Assumptions and Dependencies](#key-assumptions-and-dependencies)
- [Contributing](#contributing)

---

## Overview

GoMingle is a social dining and restaurant booking platform for the Karachi food and beverage market. It combines curated restaurant discovery, group coordination and verified post-dining reviews, and it gives restaurants a way to enforce booking commitments.

This repository is the single source of truth for the project: requirement analysis, formal documentation, design assets and source code. It was prepared by **Team GoMingle** as part of the **NUCES MS Practicum**.

## Team

**Team GoMingle**, NUCES MS Practicum

| Name | Roll No. |
|---|---|
| Syed Rameez Ali | 25K-8302 |
| Rahim Ahmed Khan | 25K-8303 |
| Sheikh Raees Raza | 25K-8323 |

**Current phase: Development.** Requirements and specifications are complete; the `Development` folders are where active work now happens.

## Problem statement

Karachi has over 2,600 licensed restaurants, yet the sector has an unresolved structural gap:

- **Restaurants cannot enforce booking commitments.** Industry estimates put the no-show rate at 5-20% of reservations. With an average cover of PKR 2,500-4,000, the annual cost runs into hundreds of millions of PKR.
- **Diners lack a trusted, social-first platform.** There is no single place combining curated discovery, group coordination and reviews that cannot be faked.

## Core flow

The MVP is deliberately focused on one end-to-end journey:

```mermaid
flowchart LR
    A[Discover] --> B[Book]
    B --> C[Secure with card]
    C --> D[Dine]
    D --> E[Pay in app]
    E --> F[Verified review]
```

| Capability | How it works |
|---|---|
| **Booking commitment** | A card pre-authorisation hold is placed at booking and captured at the 24-hour confirmation trigger. No-show penalties follow in Phase 2. |
| **Platform fee** | Post-dining in-app payment is split to the restaurant after an admin-configured platform commission on every confirmed booking. |
| **Verified reviews** | Reviews unlock only after a booking reaches *Completed* status, so the review corpus cannot be faked. |
| **Phase 2 data foundation** | Every booking, arrival and review builds the dataset needed for AI analytics and dynamic pricing. |

## Products

GoMingle is delivered as three products that share one backend:

| Product | Audience | Platform |
|---|---|---|
| **Mingler App** | Diners | Flutter, iOS and Android |
| **Partner Portal** | Restaurant partners | Web (React.js) |
| **Admin Panel** | GoMingle operations team | Web (React.js) |

## Technology stack

| Layer | Technology |
|---|---|
| Mobile app | Flutter (single codebase for iOS and Android) |
| Web (Partner Portal, Admin Panel) | React.js |
| Backend | NestJS modular monolith (today on Vercel, planned AWS ECS Fargate) |
| Data | PostgreSQL (today Neon via Vercel; planned Amazon RDS), Redis (locking and queues), Elasticsearch / OpenSearch (discovery) |
| Auth | Amazon Cognito behind an Application Load Balancer |
| Infrastructure | AWS CDK, hosted in AWS `me-central-1` (UAE) |
| Notifications | Firebase FCM, email and SMS gateways |
| Security | OWASP Top 10 scanning via Snyk in CI/CD, AES-256 at rest, TLS 1.3 in transit. No card data is stored on GoMingle infrastructure. |

## Delivery plan

A 42-week, phase-gated plan following a hybrid Agile approach with five formal milestone gates and a specs-first build process.

| Phase | Weeks | Focus |
|---|---|---|
| **1. Requirements & Specs** (complete) | W1-W11 | Requirements, feature specs and sign-off, UI/UX design in Figma, system and API architecture, AWS CDK stacks, CI/CD setup |
| **2. Development** (current) | W12-W32 | Infrastructure, NestJS backend (6 modules), payment pre-auth lifecycle, Flutter Mingler App, Partner Portal and Admin Panel. Staging checkpoint at W20 |
| **3. Regression & UAT Deployment** | W33-W42 | Full regression, security scan, client UAT (W36-W38), production deployment, hypercare and 30-day post-deployment checks |

The specification phase locks **3 products, 16 features and 50 sub-features** before production code begins.

## Scope estimate

User stories were sized using T-shirt estimates (relative complexity, not hours).

| Product | XS | S | M | L | XL | XXL | Stories |
|---|---:|---:|---:|---:|---:|---:|---:|
| Partner Portal | 1 | 3 | 4 | 4 | 1 | 0 | 13 |
| Admin Panel | 1 | 5 | 4 | 5 | 0 | 1 | 16 |
| Mingler App | 2 | 5 | 7 | 5 | 2 | 1 | 22 |
| **Total** | **4** | **13** | **15** | **14** | **3** | **2** | **51** |

## Live environment

The Admin Panel, Partner Portal and API run on **Vercel** (team `go-mingle`), deployed from this repository:

| Product | Address | Vercel project | Source folder |
|---|---|---|---|
| Admin Panel | https://gomingle-admin.vercel.app | `gomingle-admin` | `Development/Admin` |
| Partner Portal | https://gomingle-partner.vercel.app | `gomingle-partner` | `Development/Partner` |
| API | https://gomingle-api.vercel.app (`/health`) | `gomingle-api` | `Development/Backend` |

- **Flow:** work happens on a `release/vX.Y.Z` or `fix/...` branch, which gets a Vercel preview; merging the pull request into `main` deploys to production.
- **Database:** Neon PostgreSQL (free tier, Washington D.C. `iad1`) from the Vercel marketplace, connected to `gomingle-api` with the prefix `DATABASE` (`DATABASE_URL` pooled, `DATABASE_URL_UNPOOLED` direct). Migrations run by themselves when the API starts.
- **Payments:** Safepay **sandbox**. The keys live only in the `gomingle-api` project's environment variables on Vercel (and in a local `.env`), never in git.
- **Email:** sent through **Mailtrap**. For now emails land in the team's Mailtrap test inbox (Mailtrap → Sandboxes → My Inbox), not in real inboxes; switching to real delivery is a settings change (see `Development/Backend/README.md`). Admins edit the wording under **Configure → Email Templates**.
- **Google sign-in:** the Partner Portal offers *Continue with Google* (Google Cloud OAuth client; authorised origins `https://gomingle-partner.vercel.app` and `http://localhost:5174`).
- **First sign-in passwords** on a fresh database come from `SEED_ADMIN_PASSWORD` and `SEED_PARTNER_PASSWORD` on Vercel; the well-known local passwords do not work online.
- **Tracking:** every change is a Jira issue in project **GM** (Jira keys appear in commit messages and pull requests) and a row in the release table below.

All times on interest tables are **Pakistan time (PKT, UTC+05:00)**, wherever the person using the portals is.

## Repository structure

```
Go_Mingle/
├── Requirement Analysis/
│   ├── User Stories/                          Admin, Partner and Mingler user stories + T-shirt sizing
│   └── Practicum QnA/                         Answers to practicum queries
├── Documentation/
│   ├── Project Proposal/                      Project proposal presentation
│   ├── Stakeholder Analysis/                  Stakeholder analysis report
│   ├── Requirement Specification Document/    Requirement specification + legal feasibility assessment
│   ├── Project Plan/                          Project plan (schedule, budget) + risk register
│   ├── Sprint Reports/                        Sprint goals, reviews and retrospectives
│   ├── Testing/                               Test plan, test cases, test report
│   ├── Deployment Guide/                      Install, configure and deploy
│   └── Final Report/                          Final report with ROI, presentation, ROI model
├── Design/
│   ├── Admin/                                 Admin Panel designs: redesign boards (HTML) and every shipped screen in light, dark and phone
│   ├── Partner/                               Partner Portal designs: redesign boards (HTML) and every shipped screen in light, dark and phone
│   ├── Mingler/                               Mingler App designs
│   └── Design Document/                       System design diagrams (architecture, ERD, schema, class, use case, DFD, flowcharts)
├── .github/                                   CI on every pull request, Dependabot, pull request and issue templates
└── Development/
    ├── Admin/                                 Admin Panel: React 19 + TypeScript + Ant Design
    ├── Partner/                               Partner Portal: React 19 + TypeScript + Ant Design
    ├── Mingler/                               Mingler App: Flutter (scaffold)
    ├── Backend/                               GoMingle API: NestJS + PostgreSQL, shared by both portals
    ├── E2E/                                   End-to-end tests of both portals against the API (Playwright)
    ├── README.md                              How to run the platform locally
    └── run-gomingle.sh / run-gomingle.bat     Install and start the API and both portals
```

The `Design` folders are filled in as work lands for each product. Admin and Partner hold the November 2026 Candlelit redesign, as standalone HTML boards with previews, plus screenshots of every shipped screen.

## Releases

Releases up to `v0.5` are tags; later ones are `release/vX.Y.Z` branches merged into `main` through pull requests. To run any of them locally, follow [Development/README.md](Development/README.md); `main` is what runs on Vercel.

| Release | Date | Highlights |
|---|---|---|
| `v0.19.0` | 17 Dec 2026 | Picking a location fills the address, area, city and map link in the Partner Portal; the app names your area on Home and fills City and Area on the profile (GM-375) |
| `v0.18.0` | 16 Dec 2026 | Continue with Google stays inside the app (Google's account sheet, GM-373); Partner Portal location picker on OpenStreetMap with a self-filling map link (GM-374); flaky change-log test fixed (GM-316) |
| `v0.17.0` | 15 Dec 2026 | Mingler app: new app icon from the brand mark, full-bleed with no white edges, on Android, iOS and web, and a dark launch screen; filter chips sized to their labels; Home's period and distance filters as a compact switch (GM-371, GM-372) |
| `v0.16.0` | 13 Dec 2026 | Mingler app feedback round (Sprint 5): Continue with Google in the app through a browser hand-off (GM-367, migration 0024), Privacy Policy and Terms inside the app (GM-368), no upper limit on interests in the app, Admin Panel and API (GM-369), calmer sizing on every screen, a wheel date-of-birth picker and a tidy Home when no interest table is open (GM-370) |
| `v0.15.0` | 11 Dec 2026 | Mingler app Sprint 5 (GM-265): sign-up and log-in by phone or email with a 6-digit code sent to both (no passwords; texts logged, no SMS provider), onboarding (name, date of birth, gender, interests, restrictions, cuisines), location and notification permission, Home (Happening Now, Curated for you, Near Me), search, restaurant list and page, Explore map on OpenStreetMap, profile with photo and edit screens. New `/mingler/api/v1` API (auth, me, catalog, tables, restaurants) with feature tests; migration 0023. The app follows Clean Architecture with Cubits and freezed; the Mingler app workflow runs analysis, tests and the APK build on every PR (GM-1, GM-2, GM-3, GM-9 to GM-13) |
| `v0.14.4` | 25 Nov 2026 | ROI rebuilt in Pakistani rupees from 2026 research (new *ROI_Research_PKR_2026.md* with sources): Karachi salaries per role, Safepay 2.9 % + Rs 30 fees, Rs 277 = $1, free tiers of Vercel, Neon, GitHub, Jira and Figma, and no app-store, AWS or go-live costs (the app ships as an APK). Build Rs 2.45 m, 3-year ROI 219 %, payback in year 2. Updated in ROI_Model.xlsx, the Final Report and both presentations (GM-361) |
| `v0.14.3` | 25 Nov 2026 | Every remaining document on GitHub moved to the GoMingle light theme: Project Proposal deck, Requirement Specification, Legal Feasibility, Practicum Q&A, the three user-story books, the T-shirt sizing and Project Plan workbooks (logo header, brand colours, light table styling) (GM-361) |
| `v0.14.2` | 25 Nov 2026 | Practicum documents redesigned in the GoMingle light theme with the logo: branded covers, headers and tables in the Word reports, light-theme spreadsheets, and a new final presentation (HTML with motion graphics and real portal screens; PowerPoint with transitions and animations) (GM-361) |
| `v0.14.1` | 25 Nov 2026 | Practicum artifacts: Stakeholder Analysis Report (GM-356), Risk Register (GM-357), Sprint Reports with reviews and retrospectives (GM-358), Test Plan, Test Cases and Test Report (GM-359), Deployment Guide (GM-360), Final Report, Presentation and ROI model (GM-361). Project Plan budget sheet repaired (hours were #REF!, totals now 1,666 h and $26,750). New *Practicum Artifacts* table in this README maps each evaluated artifact to GitHub and Jira |
| `v0.14.0` | 25 Nov 2026 | Mingler app foundation (GM-355). The app no longer depends on the private `flutter_ether_2` SDK: it has its own Material 3 light/dark theme from the brand tokens and remembers the chosen mode. Android was moved to the current Flutter template (Kotlin DSL, Gradle 9.5, AGP 9.3). A new **Mingler app** workflow runs analysis and tests on every PR, builds the production and staging APKs, and publishes them as a GitHub release on each merge to main |
| `v0.13.12` | 20 Nov 2026 | Design folders: `Design/Admin` and `Design/Partner` now hold the Candlelit redesign boards as standalone pages (gallery in `redesign/index.html`) and screenshots of every shipped screen in light, dark and phone layouts. READMEs rewritten for both portals, the API (acting on a restaurant's behalf, two-step sign-in and sessions) and the E2E suite. Admin Notifications on a phone: the date now sits under the title, which no longer breaks mid-word (GM-352). Finances shows each restaurant's initials instead of a blank coloured square (GM-353). Empty lists on desktop (Users, Minglers, Change log, Interests, Interest tables) say so instead of showing a bare header (GM-354). Redesign regression across both portals passed (GM-343) |
| `v0.13.11` | 20 Nov 2026 | Admin Panel two-step sign-in and sessions: from the new Security page (user menu) any admin can turn on two-step sign-in. They scan a QR code with an authenticator app, confirm a 6-digit code and save ten one-time backup codes; signing in then asks for a code after the password. The page lists every device where the admin is signed in and can sign any of them out at once. A super admin can require two-step sign-in for every admin, see who has it on in Users, and turn it off for someone who lost their phone. The code boxes no longer drop digits typed quickly or filled in by the phone (GM-346) |
| `v0.13.10` | 20 Nov 2026 | Admin Panel bulk actions and CSV export: tick rows to suspend or reactivate several restaurants or Minglers, suspend, reactivate or delete admin users, approve (into one category) or decline applications, and cancel bookings of an interest table. Each one confirms with the count, shows progress and names any row that couldn't change and why; every record gets its own change-log entry. Export CSV on Restaurants, Minglers, Users, the Approval queue and a table's bookings downloads every row matching the current filters, ready for Excel (GM-345) |
| `v0.13.9` | 20 Nov 2026 | Fix: switching light/dark no longer blinks back to the old theme for a moment after the circle animation, in both portals (GM-351) |
| `v0.13.8` | 20 Nov 2026 | Admin Panel global search: press Ctrl+K (⌘K on a Mac) or the search box in the top bar to jump to any page, restaurant, Mingler, admin user or booking (type its reference, e.g. GM-123456). Results are grouped, work with the arrow keys and Enter, show only what the admin's role may open, and remember the last five places opened; works on phones too (GM-344) |
| `v0.13.7` | 20 Nov 2026 | Admin super-admin tools: a **Manage restaurant** menu on each restaurant lets GoMingle edit its details (including the map location), contacts, tables, menu options, amenities and photos on the restaurant's behalf, with the restaurant's own rules and every change in the change log; **archive** and restore a restaurant; change a booking's **seats** (card holds follow); **Message restaurants** from Notifications and delete notifications; **Timer Settings** now lists every platform timer. Fix: two admin actions in the same millisecond no longer return an error (GM-342, GM-350) |
| `v0.13.6` | 20 Nov 2026 | Both dashboards get a Download PDF button: a branded, text-based report of the chosen period (7, 30 or 90 days) with the headline figures against the period before, how bookings turned out, where the money is, upcoming tables, every day of the period, and for Admin the top restaurants and restaurant counts. Page numbers, Pakistan time, PKR (GM-340) |
| `v0.13.5` | 20 Nov 2026 | Phones: every Admin and Partner screen and tab now fits a phone (390 px) and a tablet (768 px) without sideways scrolling, checked by a new end-to-end test. Admin lists that showed only a page number when empty now say so; Restaurants and Minglers get a name search on phones; the Admin restaurant page gets the cover banner on phones too (GM-341) |
| `v0.13.4` | 20 Nov 2026 | Partner Portal: owners can import team users (Users page) and restaurant contacts (Contacts tab) from an Excel (.xlsx) or CSV file. A preview checks every row first (missing name or email, wrong email, repeated rows) and skips the ones with problems; users get a temporary password the owner sets for the file. A template can be downloaded from the dialog (GM-339) |
| `v0.13.3` | 20 Nov 2026 | Sign-in and sign-up: the story and the form now sit side by side and fit one screen, even on a 1280×720 laptop; phones show a compact headline above the form. The guest word never stops: 20 different guests take turns (Founders, Poets, Chess players, Qawwali fans, Biryani critics…), with a pause button. Switching light/dark now animates: the new theme spreads out in a circle from the switch (a colour fade on older browsers). Fix: in dark mode the selected section tab lost its label while hovered (GM-336, GM-337) |
| `v0.13.1` | 20 Nov 2026 | Inside both portals: the navigation is now a floating midnight dock with rounded corners and the restaurant profile opens with a full-width cover banner (the cover photo, or a warm gradient when none is uploaded) with the profile photo, name, status and actions laid over it; section tabs are a pill bar. Works in light and dark and on phones; every field and action is unchanged (GM-337) |
| `v0.13.0` | 19 Nov 2026 | New sign-in and sign-up in both portals ("Gathering lights"): one full-screen background in light or dark, no split. Guests glide in from the edges and take their seats around the GoMingle table, the headline names who might be sitting there ("Founders. Poets. Chess players. Tonight, at one table."), then the form rises in; everything settles within about 4 seconds and respects reduced motion (GM-336) |
| `v0.12.3` | 19 Nov 2026 | Fix: in the Admin amenity dialog, the icon search's magnifier sat out of line with its text (GM-348) |
| `v0.12.2` | 19 Nov 2026 | App start: the GoMingle table draws itself and seats its guests while the app loads, in light or dark. Every spinner is now the table filling up; seat dots on tables use the brand's candle and mint; page titles in the display face; the sidebar logo draws once per visit (GM-338, GM-337) |
| `v0.12.1` | 19 Nov 2026 | Redesigned sign-in and sign-up screens in both portals: the table mark draws itself, guests take their seats, and Partner shows an evening of tables for 2, 6 and 10 filling up; sign-up progress is a table filling seat by seat; a sun/moon switch picks light or dark before signing in; works down to phone width (GM-336, GM-335) |
| `v0.12.0` | 19 Nov 2026 | Candlelit brand foundation in both portals: the new open-seat logo (the O is a table with guests and one open seat) and favicon, Candlelit colours for light and dark, Manrope and Unbounded type, colour-blind-checked chart colours, and the light/dark switch on the sign-in screens (GM-334, GM-335). Layouts are unchanged in this release |
| `v0.11.3` | 19 Nov 2026 | Quality: a UI inventory of both portals (every screen, tab, field, column, button and dialog field: about 1,800 items, the map link included) is now checked on every build, so the redesign can change the look but never drop anything (GM-343). Fix: the API no longer stops when the database drops an idle connection (GM-347) |
| `v0.11.2` | 19 Nov 2026 | Admin Panel: amenities get an icon library of 160+ icons in 8 categories with search; admins upload their own SVG only when nothing fits. Partners keep ticking the amenities admins create (GM-333) |
| `v0.11.1` | 19 Nov 2026 | Fix: two people booking the last seat at the same moment could both get it (a table for 4 could take 10); seats are now claimed in one database step, and a failed booking gives its seats and card holds back (GM-330). Partner Portal: Integrations hidden until webhooks are delivered (GM-331) |
| `v0.11.0` | 18 Nov 2026 | Partner Portal Users: every team member now sees who has access (name, role, designation, email), read-only; only owners change the team, and the API enforces it (security fix, GM-317, GM-318). Admin Panel: edit a restaurant's Partner Portal logins (name, email, designation, Owner or Team member, active or suspended), remove access, and give owner access directly; a restaurant can have several owners but never fewer than one active owner (GM-319). Photos: cover photo and profile photo are chosen separately, each cropped by the partner (8:3 cover, round profile) (GM-320) |
| `v0.10.0` | 16 Nov 2026 | Visual polish: dashboards with charts on both portals (bookings, seats, money per day, how bookings turned out, upcoming tables with a seat map, top restaurants) from a new insights API, replacing the Admin Panel's demo dashboard; page-shaped skeletons instead of spinners, page and tab transitions, totals that count up, a celebration when a profile is sent for approval, a restaurant approved or a payout released; escrow shown as a connected flow; cover photo banner and a setup progress ring on the Partner profile; illustrated empty states; a Partner sign-in panel written for restaurant owners. All motion is under 250 ms and off under reduced motion (GM-312 to GM-314) |
| `v0.9.2` | 16 Nov 2026 | Interest table and booking statuses redesigned in both portals: a tinted pill with an icon and its own colour per stage (Completed now green, Confirmed with a live dot), a one-line explanation on hover, and a brief pulse when a status changes; Partner Portal sends an address that isn't a page to the home screen instead of a raw error (GM-311, GM-315) |
| `v0.9.1` | 16 Nov 2026 | One email, one restaurant: Google sign-in and email sign-up put an owner on the restaurant that already names their email, never on a second empty one, and the sign-in button no longer opens new accounts; Admin Panel can create a restaurant profile for an owner to complete (Add restaurant, waiting list, resend, cancel) and shows who can sign in to each restaurant, with Give access |
| `v0.9.0` | 13 Nov 2026 | Quality, speed and clean-up: an end-to-end suite that checks every screen of both portals against the API, run by GitHub Actions on every pull request; first load of the Admin Panel about half the size and of the Partner Portal about a quarter smaller; faster API cold starts and database indexes; no-show penalty email to the Mingler (GM-203 done); one-time codes lock after 5 wrong guesses and an inbox can't be flooded with codes; restaurant email shown correctly in the Admin Panel; security and caching headers on both portals; dead code and stray files removed |
| `v0.7.3` | 11 Nov 2026 | Interest table times are Pakistan time everywhere; tables take no bookings once started; cancelling a table cancels its bookings and gives the Minglers' money back; admins can edit and delete interest tables; Safepay-only card step when Safepay is connected (GM-258 to GM-262) |
| `v0.8.0` | 12 Nov 2026 | Email for partners and admins: sign-up and password-reset codes, team and admin welcomes, restaurant approved / declined / suspended / reactivated, payout released and new applications, all editable under Configure → Email Templates with preview, test send and a delivery log; *Continue with Google* on the Partner Portal (GM-274 to GM-276) |
| `v0.7.4` | 12 Nov 2026 | Cleaner, more professional portals: no payment-gateway environment labels on the escrow screens, no demo sign-in box on the Partner login, partner interest table header shows topic, date and Pakistan time; UI polish on Finances and Users; Jira reorganised into Admin / Partner / Mingler / UI Enhancements epics (GM-267 to GM-273) |
| Vercel | 11 Nov 2026 | Admin Panel, Partner Portal and API live on Vercel with a Neon database (GM-257) |
| `v0.7.2` | 11 Nov 2026 | Finances on both portals from real bookings; dinner bill at check-in; Safepay checkout for the admin card step (GM-256) |
| `v0.7.1` | 11 Nov 2026 | Admin test-card step (GM-255); payout column and seats-booked fixes |
| `v0.7` | 11 Nov 2026 | One card hold per seat; Failed collections screen (GM-203, GM-254) |
| `v0.6` | 11 Nov 2026 | Backend rebuilt in NestJS + PostgreSQL; Guests Arrived, no-show penalty and policy (GM-38, GM-203, GM-204, GM-243, GM-244) |
| `v0.5` | 9 Nov 2026 | Partner visibility shown correctly in Admin; light/dark mode in both portals; starter amenities, interests, topics and preference questions |
| `v0.4` | 9 Nov 2026 | End-to-end test fixes across both portals; clean install without demo data |
| `v0.3` | 6 Nov 2026 | Restaurant map pin from a Google Maps link |
| `v0.2` | 6 Nov 2026 | Restaurant payout bank account (IBAN) |
| `v0.1` | 6 Nov 2026 | Safepay sandbox configuration |
| `v0` | 6 Nov 2026 | First working build of the Admin Panel, Partner Portal and API |

Secrets are never committed: `Development/Backend/.env` (Safepay keys) is git-ignored. Copy `Development/Backend/.env.example` to `.env` and add your own keys. Online, the same settings are Vercel environment variables.

## Quality checks

Every pull request runs `.github/workflows/ci.yml` on GitHub Actions before anything reaches Vercel:

| Check | What it covers |
|---|---|
| API | Typecheck and the API test suite (every endpoint against recorded responses, emails, sign-in, no-show penalty, code limits) |
| Admin Panel and Partner Portal | Lint, typecheck, about 6,400 unit and component tests, production build |
| End-to-end | `Development/E2E`: starts the API and both portals, seeds one real restaurant journey, opens every screen and tab, and checks that each value on screen matches the API (see [Development/E2E/README.md](Development/E2E/README.md)) |

Dependabot proposes dependency updates weekly.

## Practicum artifacts

Where each evaluated artifact lives.

| # | Artifact | GitHub | Jira |
|---|---|---|---|
| 1 | Project Proposal | [Project_Proposal.pptx](Documentation/Project%20Proposal/Project_Proposal.pptx) | – |
| 2 | Stakeholder Analysis Report | [Stakeholder_Analysis_Report.docx](Documentation/Stakeholder%20Analysis/Stakeholder_Analysis_Report.docx) | GM-356 |
| 3 | Product Backlog | [User stories](Requirement%20Analysis/User%20Stories) and [T-shirt sizing](Requirement%20Analysis/User%20Stories/User_Stories_T-Shirt_Sizing.xlsx) | Project GM: epics GM-263 Admin Panel, GM-264 Partner Portal, GM-265 Mingler App; 93 stories with points and acceptance criteria; bugs under GM-212 |
| 4 | Project Plan & Risk Register | [Project_Plan.xlsx](Documentation/Project%20Plan/Project_Plan.xlsx), [Risk_Register.xlsx](Documentation/Project%20Plan/Risk_Register.xlsx) | GM-357; capacity and velocity in GM-277 |
| 5 | Architecture Diagram & ERD | [Design Document](Design/Design%20Document/README.md): architecture, ERD, schema, class, use case, DFD, flowcharts | GM-278 |
| 6 | Sprint Backlog & Sprint Reports | [Sprint_Reports.docx](Documentation/Sprint%20Reports/Sprint_Reports.docx) | Sprints 0–15 on board 1 (goal and capacity in each sprint); GM-358 |
| 7 | GitHub Repository & Code Review | This repository: a branch and pull request per change, CI on every pull request ([workflows](.github/workflows)), [release history](#releases) | Jira keys in every commit and pull request |
| 8 | Test Plan, Test Cases & Test Reports | [Documentation/Testing](Documentation/Testing), suites in [Development/E2E](Development/E2E/README.md) | GM-359; regression GM-343; bugs GM-212 |
| 9 | Deployment Guide | [Deployment_Guide.docx](Documentation/Deployment%20Guide/Deployment_Guide.docx) | GM-360 |
| 10 | Final Report, Presentation & ROI Report | [Documentation/Final Report](Documentation/Final%20Report): report, [presentation](Documentation/Final%20Report/Final_Presentation.html) (HTML with motion, plus PowerPoint), ROI model | GM-361 |

## Documentation index

### Requirement analysis

| Document | Description |
|---|---|
| [Admin Panel User Stories](Requirement%20Analysis/User%20Stories/Admin_Panel_User_Stories.docx) | User stories for the Admin Panel |
| [Partner Portal User Stories](Requirement%20Analysis/User%20Stories/Partner_Portal_User_Stories.docx) | User stories for the Partner Portal |
| [Mingler App User Stories](Requirement%20Analysis/User%20Stories/Mingler_App_User_Stories.docx) | User stories for the Mingler App |
| [User Stories T-Shirt Sizing](Requirement%20Analysis/User%20Stories/User_Stories_T-Shirt_Sizing.xlsx) | Relative complexity estimates for all 51 stories |
| [Practicum Queries Answered](Requirement%20Analysis/Practicum%20QnA/Practicum_Queries_Answered.docx) | Answers to practicum queries |

### Project documentation

| Document | Description |
|---|---|
| [Project Proposal](Documentation/Project%20Proposal/Project_Proposal.pptx) | Problem, solution, timeline, strategy and assumptions |
| [Requirement Specification Document](Documentation/Requirement%20Specification%20Document/Requirement_Specification_Document.docx) | Business context, solution architecture, traceability matrix, roadmap, cost breakdown and risk management |
| [Legal Feasibility Assessment](Documentation/Requirement%20Specification%20Document/Legal_Feasibility_Assessment.docx) | Legal and compliance review of the booking commitment mechanic |
| [Project Plan](Documentation/Project%20Plan/Project_Plan.xlsx) | 42-week schedule, milestones, and budget and costing (1,666 hours, $26,750) |
| [Stakeholder Analysis Report](Documentation/Stakeholder%20Analysis/Stakeholder_Analysis_Report.docx) | 11 stakeholders with role, influence, interest and expectations; influence/interest grid; engagement and communication plan; RACI (GM-356) |
| [Risk Register](Documentation/Project%20Plan/Risk_Register.xlsx) | 16 risks scored by probability × impact, with owner, mitigation, contingency, status and a heat map (GM-357) |
| [Sprint Reports](Documentation/Sprint%20Reports/Sprint_Reports.docx) | Goal, backlog, review and retrospective for Sprints 0–3, with velocity (GM-358) |
| [Test Plan](Documentation/Testing/Test_Plan.docx) | Test levels, tools, environments, entry and exit criteria, defect management (GM-359) |
| [Test Cases](Documentation/Testing/Test_Cases.xlsx) | Suite summary, all 132 end-to-end cases with results, and the defect log of 55 bugs (GM-359) |
| [Test Report](Documentation/Testing/Test_Report.docx) | 6,799 automated tests passing on main, redesign regression, defects and performance (GM-359) |
| [Deployment Guide](Documentation/Deployment%20Guide/Deployment_Guide.docx) | Prerequisites, access, local install, configuration, Vercel deployment, verification, APK install and rollback (GM-360) |
| [Final Report and ROI](Documentation/Final%20Report/Final_Report.docx) | Outcome, delivery, quality, business value, cost-benefit analysis and ROI (GM-361) |
| [Final Presentation](Documentation/Final%20Report/Final_Presentation.html) | 11-slide presentation in the GoMingle light theme with motion (logo draw, staggered reveals, count-ups, animated charts, real portal screens); open in a browser, ← → to move, F for full screen. Also as [PowerPoint](Documentation/Final%20Report/Final_Presentation.pptx) with slide transitions and entrance animations (GM-361) |
| [ROI Model](Documentation/Final%20Report/ROI_Model.xlsx) | Editable 3-year model: 307 % ROI, payback within year 2 (GM-361) |

### Design document

| Document | Description |
|---|---|
| [Admin Panel designs](Design/Admin/README.md) | Candlelit redesign boards (brand sheet, loaders, app-shell options, sign-in option D, parked directions) and every shipped Admin screen in light, dark and phone |
| [Partner Portal designs](Design/Partner/README.md) | Candlelit redesign boards (sign-in and sign-up, dashboards, sign-in options A–D) and every shipped Partner screen in light, dark and phone |
| [Design Document](Design/Design%20Document/README.md) | Architecture, ERD, database schema, class diagram, use case diagram, data flow diagrams (level 0 and 1) and flowcharts, each as Mermaid source + SVG + PNG (Jira epic GM-278) |
| Sprint capacity and velocity | On Jira: task GM-277 and every sprint goal. Team of 3 at 2 hours a day; 2-week sprints (Sprint 0–15) aligned to the project plan with the semester break 19 Dec – 24 Jan. The web portals and API are built over four sprints (Sprint 1–4: build, sign-off, quality and performance, launch readiness); the Mingler app starts in Sprint 5 after the break |

## Key assumptions and dependencies

The 42-week timeline depends on the following inputs. Any slippage affects the delivery window.

- Payment gateway sandbox and production accounts
- Specifications frozen by the end of Week 11
- Practicum supervisor reviews and sign-offs within agreed academic timelines
- At least 3-5 sample restaurant profiles (real or simulated) for UAT by Week 32
- Legal compliance of the pre-authorisation penalty mechanic with Pakistan's consumer protection principles and the payment gateway's terms

The full list is in the Project Proposal and the Requirement Specification Document.

## Contributing

1. Keep each artifact in the folder that matches its product (`Admin`, `Partner` or `Mingler`) and phase (`Requirement Analysis`, `Documentation`, `Design` or `Development`).
2. Use descriptive file names with underscores, for example `Project_Plan.xlsx`.
3. Create a branch for each change and open a pull request rather than committing directly to `main` once development begins.
4. Write clear commit messages, for example `docs: update project plan` or `feat(mingler): add booking screen`.

---

<sub>NUCES MS Practicum | Team GoMingle</sub>
