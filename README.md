# PlayNepal

Sports coordination platform for Nepal. Find players, join or create games, discover tournaments, and book venues.

## Run the app

```bash
flutter pub get
flutter run
```

Choose an Android emulator, a connected Android phone, or an iOS simulator.

Demo login:

- Email: `demo@playnepal.com`
- Password: `PlayNepal1`

## Authentication

Login and registration currently use an in-memory mock (`MockAuthService`). Replace it with a backend `AuthService` when the API is ready. Do not store passwords on the device.
