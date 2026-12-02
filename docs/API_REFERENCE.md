# Physio Prime — API Reference

Base URL: `https://your-domain.com/api/v1` (or the `API_URL` build-time define in the app).

All authenticated endpoints require `Authorization: Bearer <supabase_jwt>`.

Money values are in **Indian paise** (integer). Divide by 100 for rupees. Format as `₹X,XXX`.

---

## Public Endpoints (no auth)

### Health

```
GET /health
→ { ok: true, db: "ok", ts: "2026-08-10T..." }
```

### Doctors — List

```
GET /doctors
Query params:
  q          string   search (name, title, specialty)
  category   string   category slug filter
  symptom    string   symptom slug filter
  mode       "home" | "online"
  gender     "male" | "female"
  maxFee     number   max fee in paise
  sort       "recommended" | "price_low" | "rating" | "experience"
  area       string   area name filter (joins doctor_locations)

→ {
    doctors: [{
      id: string (slug),
      name, title, specialty, slug, photo,
      rating: number,
      reviewCount, experienceYears, patientsTreated: number,
      languages: string[],
      location: { area, city, address },
      fees: { home?: number, online?: number },
      nextAvailable: string (date),
      verified: boolean,
      featured: boolean,
      gender: string,
      bio: string,
      expertise: string[],
      treatments: string[],
      homeVisitsEnabled: boolean,
      locations: [{ id, name, area, city, active, isPrimary }]
    }]
  }
```

**Note:** `id` in the response is the doctor's `slug`. Use this as the route param in `/doctor/:id`.

### Doctors — Detail

```
GET /doctors/:slug

→ {
    doctor: {
      id (slug), name, title, specialty, slug, photo,
      rating, reviewCount, experienceYears, patientsTreated,
      languages, location, fees, nextAvailable,
      verified, featured, gender, bio,
      education: [{ role, institution, period }],
      experience: [{ role, institution, period }],
      registration: { number, council },
      expertise, treatments,
      homeVisitsEnabled,
      locations: [{ id, name, area, city, active, isPrimary }]
    }
  }
```

### Doctors — Available Slots

```
GET /doctors/:slug/slots?date=YYYY-MM-DD

→ {
    date: "2026-08-10",
    windows: [{
      start: "09:00",
      end: "12:00",
      slots: ["09:00-09:30", "09:30-10:00", ...],
      capacity: number,
      booked: number
    }]
  }
```

### Doctors — Areas

```
GET /doctors/areas
→ { areas: ["Andheri", "Bandra", ...] }
```

### Doctors — Master Locations

```
GET /doctors/locations/master
→ { areas: [...], cities: [...], panIndia: boolean }
```

### Categories

```
GET /categories
→ { categories: [{
    id (slug), title, slug, description, image,
    color, conditions: string[], sortOrder
  }] }
```

### Symptoms

```
GET /symptoms
→ { symptoms: [{
    id (slug), title, slug, iconName, description,
    symptomsList, treatment,
    popularFor: string | string[],
    recoveryEstimate, image, sortOrder
  }] }
```

### CMS Content

```
GET /cms/:page
→ { sections: [{ id, page, key, data: object, sortOrder }] }
```

`:page` is one of `home` | `about` | `footer`.

### Blog — Published Posts

```
GET /blog/posts
Query params:
  q          string   search in title/content
  category   string   category slug
  tag        string   tag slug
  page       number   (default 1)
  pageSize   number   (default 10, max 50)
  sort       "newest" | "oldest" | "popular"

→ {
    posts: [{
      id, title, slug, excerpt, content,
      featuredImage, status, authorType, authorId,
      publishedAt, createdAt, updatedAt,
      category: { id, name, slug, color } | null,
      tags: [{ id, name, slug, color }]
    }],
    pagination: { page, pageSize, total, pages }
  }
```

### Blog — Single Post

```
GET /blog/posts/:slug

→ { post: { ...same as above, with full content } }
```

### Blog — Categories

```
GET /blog/categories
→ { categories: [{ id, name, slug, description, color, sortOrder }] }
```

### Blog — Tags

```
GET /blog/tags
→ { tags: [{ id, name, slug, color }] }
```

---

## Auth Endpoints

### Register

```
POST /auth/register
Body: { email, password, name }
→ Supabase creates the auth account. On first login, the app user row is auto-created.
```

### Login

```
POST /auth/login
Body: { email, password }
→ { session: { access_token, refresh_token, expires_in, ... }, user: { ... } }
```

**In practice:** Use the Supabase JS client directly for register/login — the API's `/auth/register` and `/auth/login` are thin wrappers. The app should use:

```typescript
const { data, error } = await supabase.auth.signInWithPassword({ email, password });
// The Supabase SDK persists the session; the API client reads session.access_token per request.
```

### Get Current User

```
GET /auth/me  (requires auth)

→ {
    user: {
      id: number,
      email: string,
      name: string,
      role: "patient" | "doctor" | "admin",
      phone: string | null,
      status: string,
      gender: string | null,
      dob: string | null,
      weight: string | null,
      height: string | null,
      address: object | null
    }
  }
```

### Update Profile

```
PATCH /auth/me  (requires auth)
Body: {
  name?: string,
  phone?: string | null,
  gender?: "male" | "female" | "other" | null,
  dob?: "YYYY-MM-DD" | null,
  weight?: number | null,
  height?: number | null,
  address?: { street?, city?, state?, pincode?, ... } | null
}

→ { user: { ...same as GET /auth/me } }
```

---

## Patient Endpoints (role: patient)

### Notifications — Inbox

Messages already stored when a booking is confirmed, rescheduled, reminded, or cancelled.

```
GET /me/notifications
→ { notifications: [{ id, title, body, template, read, bookingId, createdAt }] }

GET /me/notifications/unread-count
→ { count: number }

PATCH /me/notifications/:id/read
PATCH /me/notifications/read-all
```

`bookingId` is the appointment id (for example `APT-123456`) when the message is tied to a booking.

### Appointments — List Mine

```
GET /appointments  (requires auth + patient role)

→ {
    appointments: [{
      id: string (bookingId, e.g. "APT-123456"),
      doctorId: number,
      doctor: { id, slug, name, title, specialty, photo, location },
      mode: "home" | "online",
      date: "YYYY-MM-DD",
      timeSlot: "HH:MM-HH:MM",
      status: "upcoming" | "completed" | "cancelled",
      symptom: string | null,
      feePaise: number,
      address: object,
      paymentMode: "prepay" | "postpay",
      paymentStatus: "pending" | "paid" | "refunded" | "failed",
      patientName, patientPhone, patientEmail,
      patientGender, patientAge, patientWeight, patientHeight,
      patientRelation: string | null,
      videoCallLink: string | null,
      cancellationReason: string | null,
      createdAt: Date
    }]
  }
```

### Appointments — Get One

```
GET /appointments/:bookingId  (requires auth + patient role, must own)

→ { appointment: { ...same shape as above } }
```

### Appointments — Create (Book)

```
POST /appointments  (requires auth + patient role)
Body: {
  doctorSlug: string,          // doctor's slug
  mode: "home" | "online",
  date: "YYYY-MM-DD",
  slot: "HH:MM-HH:MM",       // from /doctors/:slug/slots
  symptom?: string,
  patientName: string,
  patientPhone: string,
  patientEmail?: string,
  patientGender?: "male" | "female" | "other",
  patientAge?: number,
  patientWeight?: number,
  patientHeight?: number,
  patientRelation?: string,    // "For someone else" — relationship string
  address?: object,            // { street, city, state, pincode, ... }
  paymentMode?: "prepay" | "postpay"  // default "prepay"
}

→ 201 {
    appointment: { ...serialized appointment },
    razorpayOrder: { id: string, amountPaise: number } | null
  }
```

If `razorpayOrder` is present, open Razorpay checkout with that order ID.
If null, the doctor's Razorpay is not configured — booking proceeds without online payment.

### Appointments — Verify Payment

```
POST /appointments/:bookingId/verify  (requires auth + patient role)
Body: {
  razorpayPaymentId: string,
  razorpaySignature: string
}

→ { appointment: { ...serialized, paymentStatus: "paid" } }
```

### Appointments — Reschedule

```
POST /appointments/:bookingId/reschedule  (requires auth + patient role)
Body: { date: "YYYY-MM-DD", slot: "HH:MM-HH:MM" }

→ { appointment: { ...updated } }
```

### Appointments — Cancel

```
POST /appointments/:bookingId/cancel  (requires auth + patient role)
Body: { reason?: string }

→ { appointment: { ...updated, status: "cancelled" } }
```

**Policy:** Patient-initiated cancellations are non-refundable per Terms.

### Reviews — Create

```
POST /reviews  (requires auth + patient role)
Body: {
  appointmentId: number,   // internal DB id, not bookingId
  rating: 1-5,
  comment?: string
}

→ { review: { id, appointmentId, doctorId, rating, comment, createdAt } }
```

Only allowed on completed appointments owned by the patient. One review per appointment.

---

## Doctor Portal Endpoints (role: doctor)

**Note:** These are used by the admin/doctor portal (`admin/`). The mobile app for patients doesn't call these. Include here for completeness.

### Doctor — Appointments

```
GET /doctor/appointments?status=...&from=...&to=...
PATCH /doctor/appointments/:id   { status: "completed" | "no-show", notes?: string }
POST  /doctor/appointments/:id/prescription  { diagnosis, medicines, advice, followUpDate }
```

### Doctor — Schedule

```
GET  /doctor/schedules
PUT  /doctor/schedules  { schedules: [{ dayOfWeek, windowStart, windowEnd, maxPatients, active }] }
```

### Doctor — Profile

```
GET   /doctor/profile
PATCH /doctor/profile  { bio, expertise, treatments, fees, ... }
```

### Doctor — Patients

```
GET /doctor/patients
GET /doctor/patients/:id
```

### Doctor — Earnings

```
GET /doctor/earnings?period=week|month|year|custom&from=...&to=...
GET /doctor/payments?status=...&page=...&pageSize=...
GET /doctor/payouts
POST /doctor/payouts  { amountPaise, paymentMethod, notes }
```

### Doctor — Blog

```
GET    /doctor/blog/posts?page=...&status=...
GET    /doctor/blog/posts/:id
POST   /doctor/blog/posts  { title, content, excerpt, categoryId, tagIds, status, featuredImage }
PATCH  /doctor/blog/posts/:id  { ... }
DELETE /doctor/blog/posts/:id
GET    /doctor/blog/categories
GET    /doctor/blog/tags
```

### Doctor — Messaging

```
GET    /doctor/messages/conversations
POST   /doctor/messages/conversations  { doctorId }
GET    /doctor/messages/:conversationId
POST   /doctor/messages/:conversationId  { body }
GET    /doctor/messages/unread-count
PATCH  /doctor/messages/read  { conversationId }
```

### Doctor — Notifications

```
GET  /doctor/notifications
GET  /doctor/notifications/unread-count
PATCH /doctor/notifications/:id/read
PATCH /doctor/notifications/read-all
```

### Doctor — Community

```
GET    /doctor/community/posts?category=...&sort=...&q=...
GET    /doctor/community/posts/:id
POST   /doctor/community/posts  { title, body, categoryId, tags }
POST   /doctor/community/posts/:id/replies  { body, parentId? }
POST   /doctor/community/votes  { postId?, replyId?, value: 1 | -1 }
POST   /doctor/community/posts/:id/accept/:replyId
GET    /doctor/community/my-posts
```

### Doctor — Locations

```
GET    /doctor/locations
POST   /doctor/locations  { name, address, area, city, ... }
PATCH  /doctor/locations/:id  { ... }
DELETE /doctor/locations/:id
PATCH  /doctor/locations/:id/primary
```

---

## Admin Endpoints (role: admin)

Used by the admin dashboard. Not consumed by the patient mobile app.

```
GET    /admin/insights?from=...&to=...
GET    /admin/doctors           PATCH /admin/doctors/:id
GET    /admin/doctors/:id/clients
POST   /admin/doctors/:id/approve
GET    /admin/doctor-applications
POST   /admin/doctor-applications/:id/decide  { decision: "approved" | "rejected", notes }
GET    /admin/patients          GET /admin/patients/:id
GET    /admin/appointments      (filters: status, paymentStatus, from, to, doctorId, mode, q, page, pageSize)
POST   /admin/users             PATCH /admin/users/:id
CRUD   /admin/categories        CRUD /admin/symptoms
CRUD   /admin/cms/:page/:key
GET    /admin/reviews           PATCH /admin/reviews/:id/approve   DELETE /admin/reviews/:id
GET    /admin/prescriptions
GET    /admin/notifications     POST /admin/notifications/:id/retry
GET    /admin/payouts           PATCH /admin/payouts/:id  { status, notes }
GET    /admin/payments          (grouped by payment status)
GET    /admin/blog/posts        CRUD /admin/blog/posts
CRUD   /admin/blog/categories   CRUD /admin/blog/tags
GET    /admin/profile           PATCH /admin/profile
```

---

## Error Responses

All errors follow:

```json
{
  "error": {
    "message": "Human-readable error message",
    "issues": [{ "message": "Zod validation detail" }]
  }
}
```

Common status codes:
- `400` — validation error / bad request
- `401` — unauthorized (missing or invalid token)
- `403` — forbidden (wrong role or not owner)
- `404` — not found
- `409` — conflict (slot already booked, duplicate review)
- `500` — internal server error (message hidden in production)
