# CareAlert

Veterinary clinic app for Mobile Computing Assignment 3.

## Folders

- `carealert/` Flutter Android app
- `backend/` Node.js + Express server
- `screenshots/` real emulator screenshots
- `test_output/` saved test logs
- `scripts/generate_pdf.py` builds `CareAlert_Assignment3.pdf`

## Firebase files (do not commit secrets)

1. Download `google-services.json` from the Firebase console for Android package `com.carealert.carealert`.
2. Put it here:

   `carealert/android/app/google-services.json`

3. Download a Firebase service account key from Project settings > Service accounts > Generate new private key.
4. Put it here:

   `backend/serviceAccountKey.json`

The service account key must stay private. It is gitignored and must not be placed in a shared zip.

This project was connected to Firebase project `ass-3-be105`. Local copies of both files are used when running the app and backend. They are still excluded from `CareAlert_Code.zip`.

Without these files, local register/login, SQLite CRUD, and the offline sync queue still work. Real push notifications need both files.

## API key (do not commit)

1. Copy `backend/.env.example` to `backend/.env`.
2. Copy `carealert/.env.example` to `carealert/.env`.
3. Put the same long random value in `CARE_ALERT_API_KEY` in both files.

`.env` files are gitignored. The backend refuses to start without `CARE_ALERT_API_KEY`.

## Run the backend

```
cd backend
npm install
npm start
```

The API listens on port 3000. The Android emulator reaches the PC at `http://10.0.2.2:3000`. Every `/api` request must send `X-API-Key`.

## Run the app

```
cd carealert
flutter pub get
flutter run --dart-define-from-file=.env
```

## Run tests

```
cd carealert
flutter test
cd ../backend
npm test
```

## Screenshots

```
cd carealert
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/screenshots_test.dart
```
