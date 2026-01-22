# Map Explorer

A modern, feature-rich Flutter application for exploring maps and location-based services. Built with a focus on beautiful UI and robust functionality.

## 🚀 Features

- **Interactive Map**: Seamless map navigation using OpenStreetMap.
- **Live Location Tracking**: Real-time user location updates with high accuracy.
- **Location Sharing**: Share your current coordinates and Google Maps link with friends via any app.
- **Beautiful UI**: Modern, clean interface designed with the Forui design system.
- **Visual Feedback**: Animated markers, floating action buttons, and informative snackbars.
- **Coordinate Display**: View precise latitude and longitude of any selected point on the map.
- **User Authentication**: Secure login and registration flow (Integrated with backend).

## 🛠️ Tech Stack

- **Framework**: [Flutter](https://flutter.dev/)
- **Language**: [Dart](https://dart.dev/)
- **State Management**: [Riverpod](https://riverpod.dev/)
- **Maps**: [flutter_map](https://pub.dev/packages/flutter_map) & [latlong2](https://pub.dev/packages/latlong2)
- **Location**: [geolocator](https://pub.dev/packages/geolocator)
- **Networking**: [Dio](https://pub.dev/packages/dio)
- **Sharing**: [share_plus](https://pub.dev/packages/share_plus)
- **Local Storage**: [shared_preferences](https://pub.dev/packages/shared_preferences)

## 📱 Screenshots

<!-- Add screenshots here -->
*(Placeholders for future screenshots)*

## ⚙️ Installation & Setup

Follow these steps to get the project running on your local machine.

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Latest Stable)
- [Android Studio](https://developer.android.com/studio) or [VS Code](https://code.visualstudio.com/) with Flutter extensions.
- An Android Emulator or Physical Device.

### Steps

1. **Clone the Repository**

   ```bash
   git clone <repository-url>
   cd map
   ```

2. **Install Dependencies**

   Fetch all the required packages listed in `pubspec.yaml`.

   ```bash
   flutter pub get
   ```

3. **Run the App**

   Launch the application on your connected device or emulator.

   ```bash
   flutter run
   ```

## 🔧 Configuration

### API Setup

1. Create a `.env` file in the root directory.
2. Add your API base URL:

   ```bash
   API_BASE_URL=https://your-api-url.com
   ```

### Location Permissions

**Android**
Ensure your `android/app/src/main/AndroidManifest.xml` includes the following permissions:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

**iOS**
Ensure your `ios/Runner/Info.plist` includes keys for location usage descriptions:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>This app needs access to location when open.</string>
```

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.
