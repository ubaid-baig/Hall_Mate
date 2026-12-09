# 🏛️ Hall Mate

**Hall Mate** is a venue booking and management app built with **Flutter**. It connects people who want to book a venue for their event with the managers who run those venues — all in one place.

Customers can find a venue, negotiate the price with the manager, chat, and book. Venue managers can list their venue, upload photos and videos, and handle booking requests.

---

## ✨ Features

### 👤 Customer (User) Side
- Sign up, log in, and reset a forgotten password
- Browse venues by area and search for venues
- See venue details with photos and videos
- Send a booking request and **negotiate the price** with the manager
- Chat with the venue manager
- Get notifications about bookings
- Edit profile and change profile photo (camera or gallery)
- Light and dark mode

### 🏢 Venue Manager Side
- Sign up as a manager and set up a venue
- Three venue types: **Ballroom**, **Banquet** and **Outdoor**
- Upload venue photos and videos
- Manager dashboard to view and handle booking requests
- Accept, reject or counter-offer during negotiation
- Chat with customers and get notifications

---

## 🛠️ Tech Stack

| Part | Technology |
|------|------------|
| Mobile App | Flutter (Dart) |
| State Management | GetX |
| Architecture | MVC (Model – View – Controller) |
| API Calls | http |
| Local Storage | shared_preferences |
| Image Upload | image_picker |
| Fonts | google_fonts |
| Backend | Node.js + Express |
| Database | MongoDB (Mongoose) |
| App Distribution | Firebase App Distribution |

---

## 📁 Project Structure

```
hall_mate/
├── lib/
│   ├── app/            # Theme, colors, constants
│   ├── model/          # Data models
│   ├── view/
│   │   ├── user/       # Customer screens
│   │   └── manager/    # Manager screens
│   ├── controller/
│   │   ├── user/
│   │   └── manager/
│   ├── widgets/        # Reusable widgets
│   └── main.dart
├── backend/            # Node.js + Express + MongoDB server
├── assets/images/      # Logo and app images
└── pubspec.yaml
```

---

## 🚀 Getting Started

### Requirements
- Flutter SDK (Dart 3.x)
- Android Studio or VS Code
- Node.js and npm
- MongoDB
- ngrok (to share the local server)

### 1. Clone the repository
```bash
git clone https://github.com/ubaid-baig/Hall_Mate.git
cd Hall_Mate
```

### 2. Run the backend
```bash
cd backend
npm install
npm run dev
```
To use the server from a phone, open a new terminal and run:
```bash
ngrok http <PORT>
```
Copy the ngrok link and paste it as the base URL in `lib/app/api_constants.dart`.

### 3. Run the Flutter app
```bash
flutter pub get
flutter run
```

### 4. Build a release APK
```bash
flutter build apk --release
```

## 🌿 Branches

- `main` — final, stable code
- `dev` — combined work of both team members
- `dev_ubaid` — Ubaid's work (customer side)
- `dev_inshal` — Inshal's work (manager side)



