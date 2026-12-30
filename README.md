# ServeNow

> **Services When You Need Them.**

ServeNow is a full-stack, dual-role on-demand home service marketplace built with **Flutter**, **Riverpod**, **GoRouter**, and **Supabase** (PostgreSQL, Auth, Realtime, Storage, and Row Level Security).

---

## Key Features

### Onboarding & Authentication
- **Animated Welcome & Onboarding**: 3-slide interactive introduction showcasing ServeNow features, tagline, and dual-role flows.
- **Role-Based Sign Up**: Users choose whether to register as a **Customer** or **Service Provider** at sign-up (enforced via Supabase auth trigger).
- **Quick Login & Session Routing**: Automatic session-aware routing (`GoRouter`) with quick-fill support for local testing.

### Customer Experience
- **Animated Home Screen**: Auto-playing promo carousel, marketplace trust strip, location selector, staggered category grid, *Featured For You* horizontal showcase, and *Popular Services* list with shimmer loading skeletons.
- **Explore, Search & Filter**: Full-text search across services & categories, category chips, pricing type filter (`Fixed`, `Hourly`, `Starting From`), and price/date sorting.
- **Smart Booking Procedure**:
  - Inline 14-day quick date strip + 90-day calendar picker.
  - Inline time-slot grid synced with provider availability and provider-wide overlap prevention.
  - Booking summary card, Cash on Service flow, and animated confirmation dialog.
- **Booking Tracking & Reviews**: 3-step visual progress stepper (`Requested → Confirmed → Completed`), status history timeline, reason-based cancellation, and submit/edit review support.
- **Pre-Booking & Booking Chat**: Start a conversation directly from any service page or booking with a pinned mini service card, one-tap quick questions, real-time messaging, sender avatars/names, and read receipts.

### Service Provider Experience
- **Provider Dashboard**: Live overview metrics (Total Services, Active Services, Completed Bookings, Total Earnings, Average Rating), action-needed pending requests banner, customer reviews feed, and unread message/notification badges.
- **Service & Availability Management**: Create, edit, toggle visibility, upload photos, and manage both general weekly working hours and per-service availability slots.
- **Booking Management**: Status filter tabs with live counts, reason-based rejection, confirmation, and cash-collected completion (automatically updating `payment_status` to `paid`).

---

## Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter (Dart `^3.14.0`, Material 3) |
| **State Management** | `flutter_riverpod` (`^3.5.0`) |
| **Navigation** | `go_router` (`^18.1.4`) |
| **Backend & Database** | Supabase (PostgreSQL, Auth, Realtime, Storage, RLS, RPCs) |
| **Design System** | Custom **Emerald Trust** Light & Dark theme (`#059669`, `#F59E0B`) |
| **Media & Formatting** | `cached_network_image`, `image_picker`, `intl` |

---

## Project Structure

```text
lib/
├── app.dart
├── main.dart
├── core/
│   ├── config/        # Supabase configuration
│   ├── constants/     # App constants & quick-login accounts
│   ├── router/        # GoRouter setup & auth redirect guard
│   ├── services/      # Supabase client & connection provider
│   └── theme/         # Emerald Trust Light & Dark themes
└── features/
    ├── auth/
    ├── availability/
    ├── bookings/
    ├── categories/
    ├── chat/
    ├── home/
    ├── notifications/
    ├── onboarding/
    ├── profile/
    ├── provider_services/
    ├── providers/
    ├── reviews/
    └── services/
assets/
└── images/services/   # 36 curated 16:9 local service photos
```

---

## Getting Started

1. **Install dependencies**
   ```bash
   flutter pub get
   ```
2. **Configure Supabase**
   Update `lib/core/config/supabase_config.dart` with your Supabase project URL and publishable key.
3. **Run the app**
   ```bash
   flutter run
   ```
4. **Analyze & test**
   ```bash
   flutter analyze
   flutter test
   ```
