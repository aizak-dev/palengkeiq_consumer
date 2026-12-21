# palengkeiq_consumer

PalengkeIQ consumer market information application.

## Android emulator development

The default Android emulator API URL is `http://10.0.2.2:8000/api/consumer`.
Start Laravel on the host PC and run the app without an `API_BASE_URL` override:

```sh
php artisan serve --host=127.0.0.1 --port=8000
flutter run -d <emulator-device-id> --debug
```

## Physical Android development over USB

For a USB-connected phone, forward its local port 8000 to the host PC, then run
the app with a loopback API URL:

```sh
adb -s <device-id> reverse tcp:8000 tcp:8000
flutter run -d <device-id> --debug --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/consumer
```

In Android Studio, add the same `--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/consumer`
argument to the Flutter run configuration. Repeat the `adb reverse` command after
the phone reconnects. The define is read at compile time, so rebuild after changing it.

## Physical Android development over Wi-Fi

Alternatively, connect the phone and PC to the same LAN, start Laravel bound to
all interfaces, and use the PC's current LAN IPv4 address:

```sh
php artisan serve --host=0.0.0.0 --port=8000
flutter run -d <device-id> --debug --dart-define=API_BASE_URL=http://<PC-LAN-IP>:8000/api/consumer
```

The debug manifest allows local cleartext HTTP. Profile and release builds require
HTTPS. Open `http://<PC-LAN-IP>:8000/api/consumer/catalog` in the phone's browser
to check the LAN route. The bare `/api/consumer` URL is only a prefix and can return 404.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
