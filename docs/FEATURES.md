# Physio Prime Mobile — Feature Scope

Patient-facing mobile app. Mirrors the web app's patient-facing features with mobile-native UX.

---

## Phase 1 — Core (MVP)

Must ship for the app to be usable.

### Auth
- [x] Email/password signup + login (Supabase Auth)
- [x] Native Google sign-in (Google account sheet → Supabase ID-token exchange)
- [x] Forgot password → email reset link
- [x] Auth state persistence (Supabase SDK session storage, survives restart)
- [x] Auto-create patient profile on first login *(backend on first `/auth/me`)*
- [x] Logout

### Home
- [x] Search field that opens the therapist directory
- [x] Symptom chat entry point
- [x] Conditions and specialties from the API
- [x] Recommended therapists (compact list)
- [ ] Greeting header
- [ ] Next upcoming appointment on home
- [ ] Shortcut tiles for bookings

### Doctor Discovery
- [x] Doctor list with search (name, specialty, symptom keyword), specialty + consultation-mode filters, and sort by fee / rating / experience
- [x] Doctor detail page (profile, bio, education, expertise, treatments, reviews)
- [x] Available slots by date (in the booking flow)

### Booking
- [x] Three-step booking flow: schedule → patient details → review & pay
- [x] Patient name + notes for the session
- [x] Razorpay native checkout (Android SDK), key supplied at build time via `--dart-define`
- [x] Payment verification against the API
- [x] Booking confirmation screen
- [x] Guests are sent to sign-in before an appointment is created
- [ ] "For myself" / "For someone else" toggle

### Appointments
- [x] My appointments list (upcoming / completed / cancelled tabs)
- [x] Appointment detail view
- [x] Reschedule appointment
- [x] Cancel appointment

### Profile / Dashboard
- [x] View + edit profile (name, phone, gender, DOB, weight, height, address)
- [x] Appointment stats

---

## Phase 2 — Engagement

Features that increase retention and value.

### Blog
- [x] Blog listing with category/search filters
- [x] Blog detail page (render HTML content)

### Reviews
- [x] Rate + review after completed appointment
- [x] View doctor reviews on doctor detail

### Notifications
- [ ] Push notification registration — not implemented (would need FCM plus a device-token endpoint on the API)
- [x] In-app notifications for booking confirmations, reminders, and cancellations (from the API)
- [x] In-app notification inbox (`/notifications`, bell on the header, unread badge)

### Conditions / Categories
- [x] Condition detail page (symptoms, treatment info, linked doctors)
- [x] Category detail page (description, linked doctors)
- [x] Conditions and categories listed on the home screen
- [ ] Dedicated conditions hub listing (`/conditions`)

---

## Phase 3 — Nice to Have

Can ship later or defer.

### Video Consultations
- [x] "Join Call" fetches the session URL from the API and opens the meeting app/browser (`/video/:id`)
- [ ] In-app video room (native SDK)

### Chatbot
- [x] Decision-tree chatbot (`/chat`) that recommends therapists from the API
- [x] Connect to a therapist from the chat (view profile / book)

### Community
- [ ] View community posts (read-only from patient app)
- [ ] Future: patient posting

### Doctor Tracking
- [ ] Real-time tracking for home visits (requires GPS backend)
- [ ] Currently simulated on web — defer until backend is built

### Offline / Caching
- [ ] Offline doctor list cache (SQLite)
- [ ] Offline appointment cache

---

## Not In Scope (Admin/Doctor Portal)

These features live in the admin app, not the patient mobile app:

- Doctor schedule management
- Prescription writing
- Earnings / payouts
- Patient roster management
- CMS content editing
- Blog post creation/editing (TipTap)
- Insights / analytics
- Doctor messaging
- Community forum posting
- Notification retry
- Doctor application review

---

## Routes

All routes are defined in `lib/main.dart`.

| Mobile Route | Notes |
|---|---|
| `/splash` | Startup screen, then redirects to `/` |
| `/` | Home tab |
| `/doctors` | Find tab; accepts `?category=` and `?symptom=` |
| `/appointments` | Bookings tab |
| `/profile` | Profile tab |
| `/doctor/:slug` | Doctor detail |
| `/category/:slug` | Category detail |
| `/condition/:slug` | Condition detail |
| `/booking/:slug` | Three-step booking with Razorpay checkout |
| `/booking/success` | Confirmation screen |
| `/video/:id` | Join a video consultation |
| `/chat` | Symptom chat |
| `/blog`, `/blog/:slug` | Blog listing and detail |
| `/notifications` | Notification inbox |
| `/login`, `/register` | Email/password auth |
| `/about`, `/terms`, `/privacy` | Info pages, rendered in-app |

Not implemented: a `/conditions` hub, `/career`, `/pricing`.

---

## Data Flow Summary

```
Supabase Auth ←→ App (login/signup)
      ↓ JWT
      ↓
API Server ←→ PostgreSQL (via Drizzle)
      ↓
Razorpay (payment orders + verification)
      ↓
Twilio (WhatsApp/SMS notifications)
```

The mobile app only talks to:
1. **Supabase Auth** (login, signup, password reset)
2. **REST API** (`/api/v1/*`) for all data
3. **Razorpay** for payment checkout

It does NOT talk to the database, Twilio, or any other service directly.
