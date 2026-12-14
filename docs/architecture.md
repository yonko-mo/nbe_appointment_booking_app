# System Architecture

![NBE Appointment Booking — Architecture Overview](architecture_overview.svg)

The overview shows the layers and the two flows. The detailed diagram below
adds every step (R1–R7, B1–B8), the documents and the rules.

![NBE Appointment Booking — System Architecture](../images/architecture.png)

| File | Content |
|---|---|
| [`architecture_overview.svg`](architecture_overview.svg) | Overview, sized to read on a phone held sideways |
| [`../images/architecture.png`](../images/architecture.png) · [`architecture.svg`](architecture.svg) | Detailed diagram; the SVG stays sharp when zoomed |
| [`architecture.drawio`](architecture.drawio) | Editable source of both, as two pages: *Detailed* and *Overview* |

Open the `.drawio` file in [draw.io](https://app.diagrams.net) or the draw.io
VS Code extension.

## Overview

The app is a Flutter Android client that talks directly to **Firebase Cloud
Firestore**. There is no custom backend server and no Cloud Functions:
**Firestore Security Rules** enforce the booking rules on the server.

The code is organized by feature (`lib/features/booking`) in four layers. Both
the Cubits and the data layer depend on the domain's `BookingRepo` contract:
the Cubits call it, and `FirestoreBookingRepo` implements it.

| Layer | Code | Responsibility |
|---|---|---|
| Presentation · UI | `BookingPage`, `BookingView`, widgets | Arabic RTL form, input validation on the device, rendering states |
| Presentation · State | `SlotsCubit`, `BookingCubit` | Turn repository results into states (sealed classes) |
| Domain | `BookingRepo` (abstract), `BookingDetails`, `Branch`, `BookingSchedule` | The contract, the models, working days and the 24 slots in Cairo time |
| Data | `FirestoreBookingRepo`, `static_branches`, and `FirestoreService` (in `lib/core/services`) | Firestore documents, the transaction, recovery from unclear results |

- Only `main.dart` and the data layer import Firebase. The UI and the Cubits
  depend on the `BookingRepo` contract, which tests replace with a fake.
- `main.dart` is the composition root: it creates `FirestoreService`, then
  `FirestoreBookingRepo`, and passes the repository to `BookingPage` through
  constructors. There is no service locator.
- `BookingPage` creates both Cubits, passes the branch list to `BookingView`,
  and forwards the form's events to the Cubits.

## Read flow: taken slots (blue)

1. **R1** The user picks a branch and a date; `SlotsCubit.watch()` is called.
2. **R2–R3** `SlotsCubit` calls `BookingRepo.watchTakenSlots()`, which is the
   injected `FirestoreBookingRepo`.
3. **R4–R5** `FirestoreService.watch('slots', …)` opens a live query. The rules
   allow anyone to read `slots`, which hold nothing personal.
4. **R6** Only server-confirmed snapshots come back, mapped to a set of taken
   times. The stream stays open, so slots booked by others appear live.
5. **R7** `SlotsLoaded(taken)` reaches the UI, and the time field disables
   those times.

## Booking flow: create a booking (red)

1. **B1** The form is valid; `BookingCubit.submit(details)` emits
   `BookingSubmitting`.
2. **B2–B3** `BookingRepo.book()` runs in `FirestoreBookingRepo`, which builds
   three linked documents with a random `ref`.
3. **B4–B5** `FirestoreService.setAllUnlessExists()` runs a Firestore
   transaction: it reads the slot and, if it is free, creates the documents.
4. **B6** Firebase checks the commit against the Security Rules. The three
   documents are written atomically, all or none:
   - `slots/{slotId}`: makes the slot impossible to book twice;
   - `bookings/{slotId}`: the booking, never readable by the app;
   - `nationalIds/{nationalId}`: the lock for one upcoming booking per ID.
5. **B7** The result is committed, slot taken, or refused. If the reply is lost
   or times out, the repository reads the slot back and compares its `ref`.
6. **B8** `BookingSuccess` opens the success sheet; `BookingFailed` shows an
   Arabic error.

## Where the rules are enforced

The Security Rules run inside Firebase, not in the app. They accept a booking
only when all three documents are created together, with exact fields, a valid
National ID, a known branch, a Cairo date within the next 10 working days
(Sunday to Thursday) and one of the 24 slots. Nothing is updated or deleted,
except a National ID lock after its appointment date has passed.
