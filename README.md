# Family Crew - Flutter Mobile App

A private, family-centric mobile application designed to preserve family memories with unlimited photo storage, interactive multi-generational family trees, milestone tracking, and birthday notifications with WhatsApp automation.

---

## 📄 Project Plan PDF
A 6-page project specification PDF has been generated in this folder:
- **[Family_Crew_App_Plan.pdf](file:///c:/Users/Shahi/Desktop/family%20crew/Family_Crew_App_Plan.pdf)**

You can upload this PDF to ChatGPT to explore ideas, brainstorm edge cases, or refine backend architecture.

---

## 📱 Implemented UI Flow & Features

### 1. Splash Screen (`lib/screens/splash_screen.dart`)
- Lavender tree logo with *"Family Crew"* branding.
- Automatic auth gate:
  - If registered -> goes straight to **Home Dashboard**.
  - If first time -> goes to **One-Time Onboarding Screen**.

### 2. One-Time Onboarding (`lib/screens/auth/onboarding_screen.dart`)
- **Single setup forever**: Asks only **Full Name** and **Date of Birth** (interactive date picker).
- Clicking **"Register"** saves user data and transitions directly to the Home Dashboard.

### 3. Home Dashboard (`lib/screens/home/home_dashboard_screen.dart`)
- **No bottom navigation bar clutter**: Pure, modern dashboard with single-tap access to all modules.
- Header greeting: *"Hello, {Name} 👋"* + avatar with profile inspection.
- 2x3 Feature Card Grid:
  - 👥 **My Family** (`FamilyListScreen`)
  - 📅 **Calendar** (`CalendarScreen`)
  - 🎁 **Special Days** (`SpecialDaysScreen`)
  - 🌳 **Family Tree** (`FamilyTreeScreen`)
  - 📞 **Contacts** (`ContactsScreen`)
  - 📸 **Photo Vault** (`PhotoVaultScreen` - Unlimited storage tier)
- Quick View Carousel:
  - *"5 Family Members >"*
  - *"2 Upcoming Events >"*

### 4. My Family (List) (`lib/screens/family/family_list_screen.dart`)
- Filter pills: `All`, `Family`, `Relatives`, `Others`.
- Member cards with avatar photo, name, relationship, phone dialer action, and tap-to-detail.
- Floating `+` button to add new family members dynamically.
- Member Detail Screen with birthday countdown and personal photo vault.

### 5. Interactive Calendar (`lib/screens/calendar/calendar_screen.dart`)
- Month switcher `< November 2026 >`.
- Interactive date grid with highlighted selected date (Nov 12) and event dots.
- Upcoming events feed with `+` button.

### 6. Special Days (`lib/screens/special_days/special_days_screen.dart`)
- Categorized summary cards: **Birthdays (3 members)**, **Anniversaries (1 event)**, **Other Occasions (2 events)**.
- **WhatsApp Dispatch Button**: Pre-fills birthday greeting message and member's latest photo for the family WhatsApp group.
- Festive illustration card matching design.

### 7. Interactive Family Tree (`lib/screens/tree/family_tree_screen.dart`)
- Pan and pinch-to-zoom interactive canvas (`InteractiveViewer`).
- 3 Generational Tiers:
  - **Tier 1 (Grandparents)**: Ibrahim & Fathima with marriage connector.
  - **Tier 2 (Parents)**: Abdul Kareem & Asma.
  - **Tier 3 (Siblings/Children)**: Rashid, Vrishitha (Me - highlighted), Amina.
- Tap any card to open profile.

### 8. Contacts (`lib/screens/contacts/contacts_screen.dart`)
- Instant search and single-tap Phone call & WhatsApp chat buttons.

### 9. Photo Vault (`lib/screens/photos/photo_vault_screen.dart`)
- Fulfills the requirement: *"Stores everyone photo & storage should be like unlimited"*.
- Client-side WebP compression + Cloudflare R2 zero-egress architecture.
- Categorized by family member tabs and albums.
- Simulated photo upload with progress.

---

## 🚀 How to Run the App

1. Make sure Flutter is configured in your terminal:
   ```bash
   flutter pub get
   ```
2. Run on your connected device, emulator, or Chrome:
   ```bash
   flutter run
   ```

## Supabase Backend

The app persists profiles, family members, events, and private photo metadata
in Supabase PostgreSQL. Actual photos are uploaded to a private
`family-photos` Supabase Storage bucket and served through short-lived signed
URLs.

Create the tables and Row Level Security policies from the SQL supplied during
backend setup, then create a private `family-photos` bucket. Start the app
with runtime configuration; do not commit the publishable key:

```bash
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://jdilmcjskfuxefwdqrsc.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=your_publishable_key
```

Without those dart defines, the app logs a configuration message and keeps the
existing in-memory demo data so the UI remains usable locally.

After creating the private bucket, add these policies in Supabase SQL Editor so
each signed-in user's storage path is protected:

```sql
create policy "users upload own photos"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'family-photos'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

create policy "users read own photos"
on storage.objects for select to authenticated
using (
  bucket_id = 'family-photos'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

create policy "users delete own photos"
on storage.objects for delete to authenticated
using (
  bucket_id = 'family-photos'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);
```
