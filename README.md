<div align="center">

# حي — HAI 🏙️

### تطبيق حي — Smart City Reporting App

تطبيق ذكي لتسهيل التواصل بين المواطنين والجهات المسؤولة عن البنية التحتية في المدن المصرية

A smart mobile app that bridges communication between citizens and municipal authorities for infrastructure issue reporting in Egyptian cities.

**Graduation Project** — Built with Flutter, Firebase & On-Device AI

[![Flutter](https://img.shields.io/badge/Flutter-3.9+-02569B?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Backend-FFCA28?logo=firebase)](https://firebase.google.com)
[![Dart](https://img.shields.io/badge/Dart-3.9+-0175C2?logo=dart)](https://dart.dev)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

---

## 📱 About / نبذة عن التطبيق

**HAI (حي)** is a smart city reporting application that empowers citizens to report infrastructure issues — such as road damage, flooding, trash accumulation, and more — using on-device AI image classification with automatic severity and department triage, manual category override, nearby duplicate detection, offline reporting with auto-sync, real-time status notifications, a live hero leaderboard and coupon rewards, optional face verification, dark mode, and bilingual Arabic/English support.

تطبيق **حي** يمكّن المواطنين من الإبلاغ عن مشاكل البنية التحتية في مدنهم (طرق، فيضانات، نفايات...) باستخدام الذكاء الاصطناعي لتصنيف الصور تلقائياً وتحديد مستوى الخطورة والجهة المختصة، مع إمكانية تعديل التصنيف يدوياً، واكتشاف البلاغات المكررة القريبة، والحفظ دون اتصال مع المزامنة التلقائية، وإشعارات حالة البلاغات، ولوحة الأبطال والكوبونات، والتحقق من الهوية، والوضع الداكن، ودعم اللغتين العربية والإنجليزية.

### 🌐 Live Dashboard / لوحة التحكم

The admin dashboard is deployed and accessible at:

🔗 **[hai-app-eg.web.app](https://hai-app-eg.web.app/)**

> **Demo credentials / بيانات الدخول التجريبية:**
> - Email: `admin@example.com`
> - Password: `admin123`

---

## 📸 Screenshots / لقطات الشاشة

### Mobile App / التطبيق

<div align="center">
<table>
  <tr>
    <td align="center"><b>Splash Screen</b><br>شاشة البداية</td>
    <td align="center"><b>Home</b><br>الرئيسية</td>
    <td align="center"><b>AI Report</b><br>بلاغ ذكي</td>
    <td align="center"><b>AI Chat</b><br>المساعد الذكي</td>
    <td align="center"><b>Profile</b><br>البروفايل</td>
  </tr>
  <tr>
    <td><img src="assets/images/screenshots/01.png" width="160"/></td>
    <td><img src="assets/images/screenshots/02.png" width="160"/></td>
    <td><img src="assets/images/screenshots/03.png" width="160"/></td>
    <td><img src="assets/images/screenshots/04.png" width="160"/></td>
    <td><img src="assets/images/screenshots/05.png" width="160"/></td>
  </tr>
</table>
</div>

### Admin Dashboard / لوحة التحكم

<div align="center">
<table>
  <tr>
    <td align="center"><b>Dashboard Home</b> — مؤشرات الأداء</td>
    <td align="center"><b>Reports Table</b> — جدول البلاغات</td>
  </tr>
  <tr>
    <td><img src="assets/images/screenshots/06.png" width="450"/></td>
    <td><img src="assets/images/screenshots/07.png" width="450"/></td>
  </tr>
</table>
</div>

---

## ✨ Features / المميزات

| Feature | Description |
|---------|-------------|
| 📸 **AI Report Classification & Smart Triage** | On-device TFLite (`LightModel.tflite`) classifies reports (`flood`, `road`, `trash`, `other`), assigns severity & Egyptian municipal department routing, supports manual category override with AI feedback logging, and accepts optional description notes — تصنيف تلقائي بالذكاء الاصطناعي مع تحديد الخطورة والجهة المختصة |
| 📍 **Smart Duplicate Detection & Upvoting** | Checks open `active_issues` within 100m by category so citizens can confirm/upvote an existing report (`+10 pts`) instead of duplicating — اكتشاف البلاغات المكررة القريبة وتأكيدها |
| 📶 **Offline Reporting & Auto-Sync** | Queues reports locally in Hive (`offline_reports`) when offline and uploads automatically with local notification once reconnected — حفظ البلاغات بدون إنترنت ومزامنتها تلقائياً |
| 🌍 **Geolocation & Reverse Geocoding** | Tags reports with GPS coordinates and detects district names via OpenStreetMap Nominatim — تحديد الموقع الجغرافي والحي تلقائياً |
| 🛠️ **Report Tracking & Before/After Proof** | Interactive `MyReportsScreen` status filters and `ReportDetailsScreen` repair timeline with before/after photos — متابعة مراحل الإصلاح وصور قبل وبعد |
| 🤖 **AI Chat Assistant** | Groq-powered chatbot for citizen guidance — مساعد ذكي يعمل بالذكاء الاصطناعي |
| 👤 **Face Verification** | MobileFaceNet on-device face matching with Google ML Kit face detection for identity confirmation — تحقق من الهوية بالتعرف على الوجه |
| 🏆 **Gamification & Live Leaderboard** | Firestore-backed `leaderboard` with `+25 pts` per new report, `+10 pts` per duplicate confirmation, and rank progression — نظام نقاط ولوحة الأبطال المباشرة |
| 🎟️ **Live Coupons & Rewards** | Atomic points deduction and voucher code generation persisted under `users/{uid}/coupons` — استبدال النقاط بكوبونات ومكافآت حية |
| 🔔 **Real-Time Status Notifications** | Detects report status changes with local notifications, unread indicators, and persisted read state — إشعارات فورية بتحديثات البلاغات |
| 🌓 **Dark Mode & Bilingual UI** | Instant Dark/Light theme and Arabic (`RTL`) / English (`LTR`) switching via `AppSettingsCubit` & `AppStrings` — الوضع الداكن ودعم العربية والإنجليزية |
| 📝 **Profile Management & Password Reset** | Edit citizen profile synced to Firestore/leaderboard plus Firebase Auth password reset — تعديل البيانات وإعادة تعيين كلمة المرور |
| 📰 **Dynamic City News** | Firestore `city_news` feed on the Home screen with local fallback — أخبار المدينة الديناميكية |
| 🛡️ **Admin Dashboard** | Web-based React/Vite dashboard on Firebase Hosting with KPI metrics, report filtering, admin claims auth, and synced status updates across `posts` & `active_issues` — لوحة تحكم للمسؤولين |
| 🔐 **Firebase Auth** | Secure authentication with Firebase — تسجيل دخول آمن |

---

## 🏗️ Tech Stack / التقنيات المستخدمة

### Mobile App (Flutter)
| Technology | Purpose |
|-----------|---------|
| **Flutter 3.9+** / **Dart 3.9+** | Cross-platform mobile framework (Dart 3 sealed classes, no Freezed / no `build_runner`) |
| **BLoC / Cubit** | State management |
| **get_it** | Dependency injection |
| **Firebase Auth** | Authentication & password reset |
| **Cloud Firestore** | NoSQL database & real-time updates |
| **Firebase Storage** | Storage rules & cloud storage support |
| **TFLite Flutter** | On-device AI inference |
| **Google ML Kit** | Face detection |
| **Groq API** | AI chat assistant |
| **Cloudinary** | Image upload CDN |
| **OpenStreetMap Nominatim** | Reverse geocoding for neighborhood/district names |
| **connectivity_plus** & **Hive** | Network monitoring, offline report queue & local caching |
| **flutter_local_notifications** | Local report status & offline-sync notifications |
| **flutter_test** | Automated unit & widget test suite |

### Admin Dashboard
| Technology | Purpose |
|-----------|---------|
| **React** (Vite) | Web dashboard framework |
| **Firebase Auth** | Admin authentication |
| **Cloud Firestore** | Real-time data |
| **Firebase Hosting** | Deployment at [hai-app-eg.web.app](https://hai-app-eg.web.app/) |

---

## 📁 Project Structure / هيكل المشروع

```
hai_app/
├── lib/
│   ├── main.dart                    # App entry point
│   ├── app_router.dart              # Named route definitions
│   ├── firebase_options.dart        # Firebase config (auto-generated)
│   ├── core/
│   │   ├── di/                      # Dependency injection (get_it)
│   │   ├── data/                    # Shared data utilities
│   │   ├── extensions/              # Dart extension methods
│   │   ├── helpers/                 # Route names, constants
│   │   ├── l10n/                    # Bilingual Arabic/English strings (app_strings.dart)
│   │   ├── network/                 # API clients (Dio) & ApiResult union
│   │   ├── services/                # Classification, triage, geocoding, offline sync, notifications & face services
│   │   ├── settings/                # Theme & locale state (app_settings_cubit.dart)
│   │   ├── storage/                 # Local storage helpers
│   │   └── styling/                 # App colors, themed AppText & text styles
│   └── features/
│       ├── auth/                    # Login, signup, password reset, ID card, face verification
│       ├── chat/                    # AI chatbot (Groq)
│       ├── coupons/                 # Live rewards & atomic coupon redemption
│       ├── home/                    # Main home screen, city news & navigation shell
│       ├── leaderboard/             # Live hero points leaderboard
│       ├── notification/            # Report status & local notifications
│       ├── post/                    # Report creation (AI triage, duplicate check, offline queue)
│       ├── profile/                 # User profile editing & app settings
│       ├── report/                  # My reports list & report details (timeline, before/after proof)
│       ├── splash/                  # Splash screen
│       ├── welcomeboard/            # Onboarding
│       └── worker/                  # Municipal worker features
├── assets/
│   ├── icons/                       # SVG icons
│   ├── images/                      # App images & icon
│   ├── fonts/                       # Tajawal font family
│   ├── LightModel.tflite            # Image classification model (custom)
│   ├── mobilefacenet.tflite         # Face recognition model (open source)
│   └── labels.txt                   # Classification labels (flood, road, trash, other)
├── hai-dashboard/                   # React admin dashboard (Vite)
│   └── src/
├── hai-backend/                     # ⚠️ Legacy Node.js backend (see its README)
├── planning/                        # Project planning documents
├── firestore.rules                  # Firestore security rules
├── storage.rules                    # Firebase Storage rules
├── firebase.json                    # Firebase project config
└── test/                            # Unit & widget tests
```

### Architecture / البنية المعمارية

Each feature follows **Clean Architecture** with strict layer separation:

```
feature/
├── data/            # Repositories, data sources, models
│   ├── repo/        # Repository implementations
│   └── model/       # Data models & DTOs
├── domain/          # Business logic contracts (no Flutter imports)
│   ├── entity/      # Domain entities
│   └── repo/        # Repository contracts (abstract classes)
└── presentation/    # UI layer (zero business logic)
    ├── cubit/       # State management (Cubit + sealed states)
    ├── screens/     # Screen widgets
    └── widgets/     # Reusable UI components
```

---

## 🚀 Getting Started / البدء

### Prerequisites / المتطلبات

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.9+
- [Firebase CLI](https://firebase.google.com/docs/cli) (for deployment)
- Android Studio / VS Code
- A physical device or emulator (camera features need a real device)

### Setup / التثبيت

1. **Clone the repository**
   ```bash
   git clone https://github.com/blackjoker94/hai_app.git
   cd hai_app
   ```

2. **Create your environment file**
   ```bash
   cp .env.example .env
   ```
   Then fill in your API keys in `.env`:
   - `GROQ_API_KEY` — from [Groq Console](https://console.groq.com/keys)
   - `CLOUDINARY_CLOUD_NAME` & `CLOUDINARY_UPLOAD_PRESET` — from [Cloudinary](https://cloudinary.com/console)

3. **Install dependencies**
   ```bash
   flutter pub get
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

> **Note:** The app uses the existing Firebase project (`hai-app-eg`). If you want to use your own Firebase project, run `flutterfire configure` and update `firebase_options.dart`.

### Testing & Verification / الاختبارات والتحقق

- **Mobile App (Flutter):**
  ```bash
  flutter analyze
  flutter test
  ```
- **Admin Dashboard (`hai-dashboard/`):**
  ```bash
  cd hai-dashboard
  npm run lint
  npm run build
  ```

---

## 🤖 AI Models / نماذج الذكاء الاصطناعي

| Model | File | Purpose | Source |
|-------|------|---------|--------|
| **LightModel** | `assets/LightModel.tflite` | Image classification (flood, road, trash, other) | Custom — built by [@OmarSafwan](https://github.com/OmarSafwan) |
| **MobileFaceNet** | `assets/mobilefacenet.tflite` | Face embedding extraction for identity verification | Open-source pre-trained model |

The classification model runs **entirely on-device** using TFLite Flutter — no internet required for image analysis.

---

## 👥 Contributors / المساهمون

| Name | Role | GitHub |
|------|------|--------|
| **Youssef eslam** | Flutter Mobile App Developer | [@blackjoker94](https://github.com/blackjoker94) |
| **Omar Safwan** | AI / Machine Learning Engineer | [@OmarSafwan](https://github.com/OmarSafwan) |
| **Moustafa Foaad** | Backend & Dashboard Developer | — |
| **Abdelrahman Hemdan** | UI/UX Designer | — |

---

## 📄 License / الترخيص

This project is part of a graduation project. Feel free to use it as reference for learning purposes.

---

<div align="center">

**Built with ❤️ in Egypt 🇪🇬**

حي — لمدينة أذكى

</div>
