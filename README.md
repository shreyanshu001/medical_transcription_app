# Medical Scribe - AI Medical Transcription App

A production-grade Flutter app for recording medical consultations with real-time audio streaming, interruption resilience, and intelligent transcription.

## 📱 Features

### Core Features
- **Real-Time Audio Streaming**: Chunks upload to backend during recording (not after)
- **Bulletproof Interruption Handling**:
  - Phone calls (auto pause/resume)
  - App switching to other apps
  - Network outages (local queue + retry)
  - Phone restarts (persistent chunk recovery)
- **Dark/Light Theme**: Manual + system theme support (persisted, no restart required)
- **Multi-Language Support**: English/Hindi UI switching (no restart required)

### Native Features
- **Microphone Level Visualization**: Real-time audio level display
- **Gain Control**: Microphone input level adjustment (0.5x - 2.0x)
- **Native Share Sheet**: Share recordings using system UI
- **Haptic Feedback**: Vibration on key actions
- **System Notifications**: Recording status notifications
- **Background Recording**: Phone locked + app minimized

### Bonus Features
- On-device speech recognition (live transcription preview)

## 🏗️ Architecture

```
lib/
├── main.dart                          # App entry point + routing
├── models/
│   └── models.dart                    # Data models (Patient, Session, etc.)
├── services/
│   ├── auth_service.dart              # JWT token management
│   ├── api_service.dart               # Backend API communication
│   ├── recording_service.dart         # Audio recording with 1s chunking
│   ├── chunk_upload_manager.dart      # Real-time chunk streaming + retry
│   ├── chunk_persistence_service.dart # Disk persistence for recovery
│   └── call_handler_service.dart      # Phone call interruption detection
├── providers/
│   ├── auth_provider.dart             # Authentication state
│   ├── theme_provider.dart            # Theme switching (persisted)
│   ├── language_provider.dart         # Language switching (persisted)
│   └── recording_provider.dart        # Recording orchestration
├── screens/
│   ├── login_screen.dart              # User authentication
│   ├── home_screen.dart               # Patient list + settings
│   └── recording_screen.dart          # Recording with all controls
└── l10n/
    └── app_strings.dart               # English/Hindi translations
```

## 🔧 Technical Stack

- **Framework**: Flutter 3.38+
- **State Management**: Provider
- **HTTP Client**: Dio
- **Audio Recording**: record package
- **Local Storage**: SharedPreferences + Hive
- **Persistence**: File-based chunk storage
- **Platform Channels**: Android Kotlin + iOS Swift
- **Notifications**: flutter_local_notifications

## 📋 Prerequisites

- Flutter 3.10+
- Android SDK 31+ (for APK)
- Xcode 14+ (for iOS)
- Node.js backend running on `http://localhost:5000`

## 🚀 Quick Start

### 1. Setup Dependencies
```bash
flutter pub get
```

### 2. Configure Backend URL
Edit `lib/services/auth_service.dart`:
```dart
static const String _backendUrl = 'http://localhost:5000'; // Change if needed
```

### 3. Run App
```bash
# Development
flutter run

# Web (for quick testing)
flutter run -d chrome

# Android (Debug)
flutter run -d android

# iOS (Simulator)
flutter run -d "iPhone 15"
```

## 📦 Build Instructions

### Android APK (Release)
```bash
flutter build apk --release

# Output: build/app/release/app-release.apk
```

### iOS Build
```bash
# Build for simulator
flutter build ios --simulator

# Build for device (requires provisioning profile)
flutter build ios --no-codesign
```

### Platform Permissions

#### Android (AndroidManifest.xml)
- `RECORD_AUDIO` - Microphone access
- `READ_PHONE_STATE` - Detect incoming calls
- `FOREGROUND_SERVICE` - Background recording
- `INTERNET` - API calls
- `VIBRATE` - Haptic feedback

#### iOS (Info.plist)
- `NSMicrophoneUsageDescription` - Microphone access
- `UIBackgroundModes` - Audio + VoIP modes

## 🔐 Authentication

### Flow
1. User enters User ID on login screen
2. App calls `POST /v1/auth/token` with userId
3. Backend returns JWT token (24-hour expiry)
4. Token stored securely in SharedPreferences
5. All subsequent API calls include `Authorization: Bearer <token>` header

### Test Credentials
```
User ID: u1
```

## 🎤 Recording Session Flow

### Session Lifecycle
```
Start Session
    ↓
POST /v1/upload-session → Get sessionId
    ↓
For each 1-second audio chunk:
    ├→ POST /v1/get-presigned-url → Get upload URL
    ├→ PUT {presignedUrl} → Upload chunk (binary)
    ├→ POST /v1/notify-chunk-uploaded → Confirm + checksum
    └→ Save chunk to disk (for recovery)
    ↓
Stop Session
    ↓
POST /v1/session/{sessionId}/finalize → Mark complete
    ↓
Trigger backend transcription
```

### Interruption Handling

**Phone Call**:
- Incoming call detected → Auto pause recording
- Call ends → Auto resume recording
- User receives haptic feedback + notification

**App Switch**:
- Android: Foreground service keeps recording active
- iOS: Background audio mode keeps recording active
- Chunks continue uploading in background

**Network Outage**:
- Upload fails → Chunk queued locally
- Connection restored → Resume uploading from last successful chunk
- App restarts → Recover pending chunks from disk

## 🌙 Theme Management

- **Dark/Light Mode**: Toggle in settings, persisted in SharedPreferences
- **System Theme**: Automatically follow system theme
- **No Restart Required**: Theme changes apply immediately

## 🌐 Language Support

- **English** (default): `en`
- **Hindi**: `hi`
- **No Restart Required**: Language changes apply immediately
- **Persisted**: Last selected language saved to SharedPreferences

## 📊 Recording Screen UI

- **Status Indicator**: Shows "Recording", "Paused", "On Call", or "Ready"
- **Timer**: Displays elapsed time (MM:SS format)
- **Microphone Level**: Real-time audio level visualization (0-100%)
- **Gain Control**: Slider to adjust microphone gain (0.5x - 2.0x)
- **Chunk Status**: Shows pending vs uploaded chunks
- **Controls**: Start, Pause, Resume, Stop buttons

## 🧪 Test Scenarios

### Test 1: 5-Minute Recording Locked
```
1. Start recording → Lock phone
2. Expected: Audio streams to backend, no data loss
3. Verify: Check uploaded chunks count
```

### Test 2: Phone Call During Recording
```
1. Start recording
2. Incoming call → Accept call
3. Expected: Recording auto-pauses
4. Hang up → Expected: Recording auto-resumes
5. Verify: No audio lost
```

### Test 3: Network Dead Zone
```
1. Start recording
2. Enable Airplane Mode
3. Expected: Chunks queued locally
4. Disable Airplane Mode
5. Expected: Chunks upload automatically
6. Verify: All chunks uploaded successfully
```

### Test 4: App Switch
```
1. Start recording
2. Switch to Camera app → Take photo
3. Return to app
4. Expected: Recording continues, no data loss
5. Verify: Audio still streaming
```

### Test 5: App Crash + Restart
```
1. Start recording → Let it record for 10 seconds
2. Force kill app (Settings → App info → Force stop)
3. Restart app
4. Expected: Shows recovery option for pending chunks
5. Auto-resume upload of unsent chunks
```

## 📚 API Reference

### Authentication
```
POST /v1/auth/token
Body: { "userId": "u1" }
Response: { "token": "...", "expiresIn": "24h" }
```

### Sessions
```
POST /v1/upload-session
Header: Authorization: Bearer <token>
Body: { "user_id": "u1", "patient_id": "p1", "template_id": "t1" }
Response: { "sessionId": "550e8400-..." }

GET /v1/session/{sessionId}/uploaded-chunks
Response: { "uploadedChunks": [0,1,2], "lastSuccessfulChunk": 2, "totalUploaded": 3 }

POST /v1/session/{sessionId}/finalize
Body: { "totalChunks": 15 }
Response: { "status": "completed" }
```

### Chunk Upload
```
POST /v1/get-presigned-url
Body: { "sessionId": "550e8400-..." }
Response: { "presignedUrl": "http://...", "filename": "550e8400-_0.pcm" }

PUT {presignedUrl}
Body: <binary PCM data>
Response: { "status": "ok", "filename": "...", "checksum": "..." }

POST /v1/notify-chunk-uploaded
Body: { "sessionId": "...", "filename": "...", "checksum": "..." }
Response: { "status": "ok" }
```

## 🔗 Links

- **Backend API Docs**: [Full API Documentation](https://docs.google.com/document/d/1hzfry0fg7qQQb39cswEychYMtBiBKDAqIg6LamAKENI/edit?usp=sharing)
- **Postman Collection**: [Mock Backend](https://drive.google.com/file/d/1rnEjRzH64ESlIi5VQekG525Dsf8IQZTP/view?usp=sharing)
- **Backend Repository**: [Backend Code](https://github.com/your-repo/backend)

## ✅ Scoring (100 pts)

| Category | Points |
|----------|--------|
| Native Platform Mastery | 35 |
| Real-time Streaming | 25 |
| Interruption Resilience | 20 |
| Cross-Platform (APK + iOS) | 20 |
| Code Quality | 15 |
| Polish | 15 |
| Bonus (Speech Recognition) | +30 |

## 📝 Submission Checklist

- ✅ GitHub repository with Flutter source
- ✅ Android APK download link (GitHub Releases)
- ✅ iOS Loom video demonstrating all features
- ✅ Backend Docker setup (docker-compose up)
- ✅ 5-minute demo video showing interruption handling
- ✅ README with all links and setup instructions
- ✅ Flutter version: 3.38.3
- ✅ Backend URL: http://localhost:5000

## 🛠️ Development

### Running with Specific Backend
```bash
# Change backend URL in lib/services/auth_service.dart
flutter run --release
```

### Debug Mode
```bash
flutter run --debug
```

### Profile Mode (Performance Analysis)
```bash
flutter run --profile
```

## 📱 Device Testing

### Android Emulator
```bash
flutter emulators
flutter emulators launch Pixel_5_API_30
flutter run
```

### iOS Simulator
```bash
open -a Simulator
flutter run
```

## 🐛 Troubleshooting

### Build Issues
```bash
flutter clean
flutter pub get
flutter pub upgrade
flutter build apk --release
```

### Permission Denied (Android)
- Go to Settings → Apps → Medical Scribe → Permissions
- Grant Microphone, Phone, and Audio permissions

### Microphone Not Working (iOS)
- Simulator may not have microphone support
- Test on physical device or check iOS privacy settings

### Background Recording Not Working
- Verify `UIBackgroundModes` in Info.plist includes "audio"
- Check app is in foreground service (Android)

## 📞 Support

For issues or questions:
1. Check the [API Documentation](https://docs.google.com/document/d/1hzfry0fg7qQQb39cswEychYMtBiBKDAqIg6LamAKENI/edit?usp=sharing)
2. Review test scenarios above
3. Check Flutter version compatibility

## 📄 License

Proprietary - Attack Capital

---

**Version**: 1.0.0  
**Last Updated**: November 30, 2025  
**Flutter Version**: 3.38.3  
**Dart Version**: 3.10.1
