# 🏢 AIDC HRMIS — Mobile Application

[![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%230175C2.svg?style=flat&logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-brightgreen.svg)]()
[![Status](https://img.shields.io/badge/Status-Active-success.svg)]()

A modern, high-performance cross-platform mobile application developed for **Assam Industrial Development Corporation (AIDC)**. It empowers employees to perform geofenced attendance check-ins, manage leave requests, and maintain their employee profile securely.

---

## 🌟 Key Features

- **📍 Geofenced Attendance (Punch In / Out)**
  - Real-time GPS validation against verified office geofence boundaries.
  - Fast-lock location service with indoor fallback handling.

- **📸 Selfie & Verification**
  - Instant front-camera verification with zero shutter delay.
  - Optimized image compression for rapid uploads even on low-bandwidth networks.

- **📅 Attendance Calendar & Dashboard**
  - Interactive monthly calendar with real-time status indicators (Present, Absent, Leave, Late In, Early Out, Holidays).
  - Monthly statistics overview (Total working days, attendance counts, leaves taken).

- **🌴 Leave Management**
  - Real-time leave balance overview (Casual, Earned, Medical, etc.).
  - Seamless leave application with document attachment support.
  - Live approval status tracking.

- **👤 Employee Profile & Address Management**
  - View official employee credentials (Designation, Department, PF/UAN).
  - View and update Present & Permanent addresses with instant backend synchronization.

---

## 🛠️ Tech Stack

| Technology | Purpose |
| :--- | :--- |
| **Flutter & Dart** | Cross-platform UI framework & language |
| **Provider** | State management & dependency injection |
| **Dio** | REST API client with token interceptors |
| **Geolocator** | High-accuracy GPS & geofencing calculations |
| **Camera & Image Picker** | Instant selfie capture & document upload |
| **Table Calendar** | Interactive monthly attendance calendar |
| **Shared Preferences** | Secure local session persistence |

---

## 🚀 Quick Start

### Prerequisites
- Flutter SDK (`>= 3.3.0`)
- Android Studio / Xcode

### Setup & Run
```bash
# 1. Clone the repository
git clone https://github.com/SAMARJIT567/hrmis-app.git
cd hrmis-app

# 2. Install dependencies
flutter pub get

# 3. Run on connected device
flutter run
```

---

## 🔒 Required Permissions

- **Camera:** Front camera access for selfie attendance verification.
- **Location:** High-accuracy GPS for geofence validation during check-in/out.
- **Photos / Storage:** Document upload for leave applications and profile updates.

---

## 🏢 Organization

- **Organization:** Assam Industrial Development Corporation (AIDC)
- **Repository:** [SAMARJIT567/hrmis-app](https://github.com/SAMARJIT567/hrmis-app)
