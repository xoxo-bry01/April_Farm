# April Farm

A Flutter app for April Farm, a real equestrian business, built as a college project.

Customers can browse services and offers, book an arena, pick a date and time slot, and manage their bookings, horses and profile. Admins can manage bookings, availability, the arena diary, customers, invoices, offers and notifications.

## Features

### For customers
- Home, services and offers
- Booking flow: service details, calendar, time slot selection, booking details, confirmation and success screens
- My bookings, with booking details and cancellation
- Profile: my horses, payment methods, account settings, edit profile, about, and help and support
- Notifications

### For admins
- Admin dashboard and navigation
- Admin bookings: view, add, edit, cancel and view details
- Admin calendar: manage availability, add available slots, block dates and times, and edit availability
- Arena diary: daily, weekly and monthly views
- Customers: customer list and customer details
- Invoices: create, view, pay and manage invoices
- Offers: create and edit offers
- Notifications: send notifications and view notification history
- Settings: business profile, app settings and staff management

### Sign-in
- Register, log in, email verification and forgotten password, using Supabase Auth
- After sign-in, the app checks the user's type in Supabase and sends admins to the admin screens and customers to the main customer screens

## Tech stack

- Flutter and Dart
- Provider for state management (`BookingProvider`)
- Supabase for authentication and user data (`supabase_flutter`)
- `flutter_lints` for code style

## Project structure

```
lib/
  main.dart                  # App entry point, Supabase setup, auth routing
  app_colours.dart           # Shared colours
  models/
    booking.dart             # Booking model, with fromJson / toJson for Supabase
  providers/
    booking_provider.dart    # Bookings, blocked dates, notifications, admin activity
  screens/
    auth/                    # Splash, onboarding, login, register, verification
    home/                    # Home, offers
    booking/                 # Booking flow and calendar
    my_bookings/             # My bookings and booking details
    notifications/           # Notifications
    profile/                 # Profile, my horses, payments, settings
    admin/                   # Admin dashboard, bookings, calendar, diary,
                             # customers, invoices, offers, notifications, settings
    main_navigation_screen.dart
```

## Getting started

### What you need
- Flutter, SDK `>=3.0.0 <4.0.0` — tested with Flutter 3.50.1 in GitHub Codespaces
- Dart, included with Flutter

### Run it
```bash
git clone https://github.com/xoxo-bry01/April_Farm.git
cd April_Farm
flutter pub get
flutter run -d web-server
```

For a local browser run, use `flutter run -d chrome` instead of `web-server` where Chrome is available.

Supabase is configured in `lib/main.dart`. You will need the correct Supabase project URL and publishable key for your own setup.

## Notes
- Customer bookings are saved to Supabase `tblBooking` by `BookingProvider.addCustomerBooking` (UserID, SessionID/EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName). My Bookings reads them back from `tblBooking`; bookings are not yet linked to a session/event because no session or event rows exist in Supabase yet, so the booked service name and date/time are not stored on the booking row.
- This project is in active development for a presentation to the April Farm owner on Friday 4 December 2026.
