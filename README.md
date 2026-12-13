# NBE Appointment Booking

A Flutter app for booking an appointment at a National Bank of Egypt branch.
The user enters a National ID, picks a branch, a date and a free 15-minute
slot, and the booking is saved in Cloud Firestore. Firestore Security Rules
enforce the booking rules on the server.

The app was built as a junior Flutter technical assessment. It is an
unofficial demo and is not affiliated with or endorsed by the National Bank
of Egypt.

| Form | Time slots | Booked |
|---|---|---|
| ![Booking form](docs/ui_review/emulator_default.png) | ![Time slots](docs/ui_review/emulator_time_list.png) | ![Success](docs/ui_review/4_success.png) |

More screenshots, including validation, loading and error states, are in
[`docs/ui_review/`](docs/ui_review/).

## Features

- A single-screen booking form in Arabic, laid out right to left.
- National ID validation: 14 digits, starting with 2 or 3, with a real birth
  date that is not in the future. Arabic-Indic digits are accepted and
  converted.
- A list of 14 branches in Cairo, Giza and Alexandria.
- A date picker limited to the next 10 working days (Sunday to Thursday).
  Today, Fridays and Saturdays cannot be chosen.
- 24 slots from 09:00 to 14:45. Taken slots update live and appear disabled.
- One upcoming booking per National ID. A new booking is allowed once the
  previous appointment date has passed.
- Loading, success and error states. The success sheet shows the booking
  with the National ID partly masked, and the form is cleared after it is
  closed.
- Clear messages for a slot taken by someone else, a lost connection, and a
  refusal whose reason cannot be known for certain.
- Recovery from unclear results: a booking saved while its reply was lost is
  still shown as successful (see [Reliability](#reliability)).
- Screen reader support: TalkBack reads each field as one item with its label,
  value and any error, and announces taken slots as unavailable.
- The font is bundled, so the design shows correctly even offline on first
  launch.

## Tech stack

| Area | Choice |
|---|---|
| Framework | Flutter 3.50 (stable), Dart 3.14 |
| UI | `material_ui`, `flutter_localizations`, IBM Plex Sans Arabic bundled in `assets/fonts/` (SIL Open Font License) |
| State management | `flutter_bloc` (Cubit) |
| Backend | Firebase: `firebase_core`, `cloud_firestore` |
| Dates and time zones | `intl`, `timezone` (Africa/Cairo) |
| Testing | `flutter_test`, `bloc_test`, `@firebase/rules-unit-testing` with the Firestore Emulator |

## Architecture

Feature-first folders with light layers and the Repository pattern. Cubits
depend on an abstract repository, and Firebase is used only in the data layer
and `main.dart`. Dependencies are passed through constructors, without a
service locator.

![NBE Appointment Booking — System Architecture](docs/architecture.png)

The diagram shows the layers, the live read of taken slots (blue) and the
booking transaction (red). [docs/architecture.md](docs/architecture.md)
explains each step and links an overview, an SVG version and the editable
draw.io source.

```
lib/
├── main.dart                     # Firebase init, builds the repository
├── app.dart                      # MaterialApp: Arabic locale, RTL, theme
├── firebase_options.dart         # FlutterFire configuration
├── core/
│   ├── errors/                   # BookingException and Arabic messages
│   ├── helper/                   # Cairo time, National ID validation
│   ├── localization/             # Arabic locale with Western digits
│   ├── services/                 # FirestoreService (thin Firestore wrapper)
│   └── theme/                    # Colors, text styles, theme
└── features/booking/
    ├── data/
    │   ├── repos/                # FirestoreBookingRepo
    │   └── static_branches.dart  # The 14 branches
    ├── domain/
    │   ├── booking_schedule.dart # Working days, slots, booking window
    │   ├── models/               # Branch, BookingDetails
    │   └── repos/                # BookingRepo (abstract)
    └── presentation/
        ├── cubits/               # SlotsCubit, BookingCubit and their states
        └── ui/                   # BookingPage, BookingView and widgets
```

- `BookingView` is presentational. It collects and validates input and knows
  nothing about Firebase or where the branch list comes from.
- `BookingPage` gives it the branches and connects it to `SlotsCubit` (live
  taken slots for the chosen branch and date) and `BookingCubit` (submitting
  a booking).

## Firebase integration

- Firebase is initialized in `main.dart` with the FlutterFire options.
- Offline persistence is turned off, and only server-confirmed slot lists are
  shown, so a stale cache can never show a taken slot as free.
- A booking is written in one Firestore transaction: it reads the slot, then
  creates three linked documents.
- The app can read only `slots`. It never reads `bookings` or `nationalIds`,
  which hold personal data.
- There is no Firebase Authentication. Firestore Security Rules are the only
  enforcement (see [Security rules](#security-rules)).

## Firestore data structure

Every booking is three documents, created together or not at all.

| Document | Fields | Who can read it |
|---|---|---|
| `slots/{slotId}` | `branchId`, `date`, `time`, `ref` | Anyone (holds nothing personal) |
| `bookings/{slotId}` | `nationalId`, `branchId`, `branchName`, `date`, `time`, `createdAt` | Nobody through the app |
| `nationalIds/{nationalId}` | `slotId`, `date` | Nobody through the app |

- `slotId` is `{branchId}_{yyyy-MM-dd}_{HHmm}`, for example
  `cairo_moqattam_2026-12-14_1000`. One document per branch, date and time
  makes a slot impossible to book twice.
- `date` is `yyyy-MM-dd` and `time` is `HH:mm` (24-hour), stored as text so
  that no time zone conversion can shift them.
- `ref` is 32 random hexadecimal characters made by the app for each attempt.
  It identifies nobody, grants nothing and is never shown to the user.
- `nationalIds/{nationalId}` is the lock that allows one upcoming booking per
  ID. It points to the ID's latest booking.
- Nothing is updated or deleted, so earlier bookings stay as history.

## Booking rules and validation

| Rule | App | Security rules |
|---|---|---|
| National ID: 14 digits, starts with 2 or 3, real birth date not in the future | ✓ | ✓ |
| Branch is one of the 14, with its matching name | ✓ | ✓ |
| Date is one of the next 10 working days in Cairo, never today | ✓ | ✓ |
| Fridays and Saturdays are excluded | ✓ | ✓ |
| Time is one of the 24 slots, 09:00 to 14:45 | ✓ | ✓ |
| A slot can be booked only once | Taken slots disabled | ✓ |
| One upcoming booking per National ID | — | ✓ |
| Rebooking after the appointment date has passed (Cairo time) | — | ✓ |

- "Today" is always the date in Cairo, whatever the device's time zone.
- Public holidays are not excluded; only Fridays and Saturdays are.
- The National ID check covers the format only. It cannot prove that an ID
  exists or belongs to the person booking.

## Security rules

[`firestore.rules`](firestore.rules) enforces every booking rule on the
server, because without authentication anyone can call the database directly.

- **Linked documents.** Each of the three documents is allowed only if the
  other two are created in the same commit (`existsAfter`, `getAfter`).
  Writing one or two of them alone is refused.
- **No overwrites.** Slots and bookings can only be created, never changed
  or deleted. A National ID lock can be replaced only after its appointment
  date has passed in Cairo, and only for a new booking.
- **Exact fields.** Every document must have exactly the expected fields with
  valid values. `createdAt` must be the server's time.
- **Privacy.** `bookings` and `nationalIds` cannot be read, listed or queried.
  Refusals look the same whether or not a private document exists.
- **Cairo time.** The rules have no time zone database, so Egypt's summer-time
  law (UTC+3 from the last Friday of April to the last Thursday of October,
  UTC+2 otherwise) is written into them.
- **Closed by default.** Every other collection is closed.

The 14 branch IDs and names appear in both the app and the rules. A test
fails if the two drift apart.

### Reliability

A booking takes at most 20 seconds: up to 14 for the save and the rest to
check the result. When the result is unclear (a lost reply or a timeout), the
app reads the slot back:

- if the slot holds the attempt's `ref`, the booking is shown as successful;
- if it holds another `ref`, the slot was taken by someone else;
- if it does not exist, the booking was not saved.

While an earlier attempt may still be on its way, a new one does not start.
Such an attempt is remembered only while the app is running.

## Testing

```bash
flutter analyze
flutter test
```

The Flutter tests cover the schedule and booking window, National ID
validation, the repository (including lost replies, timeouts and retries),
both Cubits, the booking screen and its states, and consistency between the
app and the rules. They use fake repositories and need no Firebase
connection.

The security rules are tested against the local Firestore Emulator. The
tests use a `demo-` project ID, so they cannot reach a real Firebase project.

```bash
cd firestore_tests
npm install
npm test
```

This needs Node.js, the Firebase CLI and Java 21 or later. See
[`firestore_tests/README.md`](firestore_tests/README.md).

The rules tests cover:
- valid bookings for every branch and time;
- duplicate slots and concurrent bookings;
- one upcoming booking per ID, and rebooking at Cairo midnight;
- invalid IDs, branches, dates, times and references;
- partial, mismatched and overwriting writes;
- privacy, including refusals that reveal nothing;
- the booking window on each weekday;
- Cairo dates across summer-time changes from 2026 to 2035.

## Setup and installation

Requirements: Flutter 3.50 (stable), with the Android SDK for Android builds.

```bash
git clone https://github.com/yonko-mo/nbe_appointment_booking_app.git
cd nbe_appointment_booking_app
flutter pub get
flutter run
```

The repository includes the Firebase client configuration of the original
project, so the app runs against it as is. To use your own Firebase project:

1. Create a Firebase project and a Cloud Firestore database.
2. Run `flutterfire configure` to regenerate `lib/firebase_options.dart` and
   `android/app/google-services.json`.
3. Publish the rules with
   `firebase deploy --only firestore:rules --project <your-project-id>`.

The app has been built and run on Android only. The other platform folders
come from the Flutter template.

## Project limitations

- **No authentication.** Anyone can call the database directly. The rules
  stop invalid and duplicate bookings, but not:
  - booking with someone else's National ID, which blocks that ID until the
    date passes;
  - filling slots with made-up IDs that pass the format check;
  - learning whether an ID has an upcoming booking by trying to book with it.
- **No modification or cancellation** in the app. Staff can cancel in the
  Firebase Console by deleting all three documents of a booking.
- **Plain-text National IDs** are stored in Firestore, visible to anyone with
  Console access.
- **Public slot reads.** Heavy reading could use up the free daily quota.
- **No rate limiting and no App Check.**
- **Hard-coded summer-time law.** If Egypt changes it, the rules must be
  updated.
- **Lost replies across restarts.** An unclear booking result is remembered
  only while the app runs. After a restart the slot appears taken, but the
  app cannot confirm that the booking was the user's own.
- **Provisional branch list.** The 14 branches come from official NBE lists
  about other services. They are not confirmed to accept appointments.
- **No public holidays.** Only Fridays and Saturdays are excluded.
- **Android only.** The app has been built and run only on Android.
