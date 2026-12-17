# Family Crew

A Flutter mobile application project.

## Built With
- Flutter
- Dart
- Riverpod

## Getting Started

1. Clone the repository.
2. Run `flutter pub get`.
3. Run `flutter run`.

## Project Status

Currently under development.

## PostgreSQL (`psql`) Backend Setup

1. Update `backend/.env` with your PostgreSQL database name, user, and password.
2. Run migrations and start the Django API server:
   ```bash
   cd backend
   python manage.py migrate
   python manage.py runserver 0.0.0.0:8000
   ```
3. Run Flutter connected to the API:
   - Android emulator: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`
   - Windows / Web: `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000`
