# map_location_picker

A Flutter package for picking locations on a map. Supports both **Google Maps** and **Yandex Maps**.

## Features

- Pick a location by panning the map
- Center marker with bounce animation
- Reverse geocoding (address from coordinates)
- Support for Google Maps and Yandex Maps
- Easy-to-use API

## Usage

```dart
import 'package:map_location_picker/map_location_picker.dart';

// With Google Maps
MapLocationPickerScreen(
  provider: MapProvider.google,
  onLocationPicked: (LocationData location) {
    print('Selected: ${location.latitude}, ${location.longitude}');
  },
);

// With Yandex Maps
MapLocationPickerScreen(
  provider: MapProvider.yandex,
  onLocationPicked: (LocationData location) {
    print('Selected: ${location.latitude}, ${location.longitude}');
  },
);
```

## Configuration

### Android

#### Google Maps
Add your API key to `android/app/src/main/AndroidManifest.xml`:
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_GOOGLE_MAPS_API_KEY"/>
```

#### Yandex Maps
Add your API key to `android/app/src/main/AndroidManifest.xml`:
```xml
<meta-data
    android:name="com.yandex.maps.api_key"
    android:value="YOUR_YANDEX_MAPS_API_KEY"/>
```

### iOS

#### Google Maps
Add your API key to `ios/Runner/AppDelegate.swift`:
```swift
GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY")
```

#### Yandex Maps
Add your API key to `ios/Runner/Info.plist`:
```xml
<key>YandexMapApiKey</key>
<string>YOUR_YANDEX_MAPS_API_KEY</string>
```

## Example

See the `example/` directory for a complete example app.
