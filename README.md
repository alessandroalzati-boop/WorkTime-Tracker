# WorkTime – Work Hours Tracker

**WorkTime** is a Flutter-based mobile application designed to help users manage and track their daily working hours in a simple, organized, and intuitive way.

The application allows users to record their work sessions, monitor their daily activity, review their work history, and view monthly summaries. It also provides customizable settings and profile management to offer a more personalized user experience.

WorkTime is designed with a clean and user-friendly interface, making it easier to keep track of working hours and manage daily schedules without unnecessary complexity.

> **Note:** This project was transferred from another repository, so it does not contain the complete commit history. To explore the previous development history and access the original repository, visit:
>
> [WorkTime_app – Original Repository](https://github.com/alessandroalzati-boop/WorkTime_app.git)

**Application language:** Italian 🇮🇹

---

## Features

### ⏱️ Work Time Tracking
- Start and stop work sessions using an integrated timer.
- Track daily working hours.
- Automatically calculate the duration of work sessions.
- Restore an active work session when reopening the application.
- Manage working schedules and breaks.

### 📅 Work History
- View previously recorded work sessions.
- Browse daily work activity.
- Access detailed information about individual working days.
- Keep track of completed work sessions.

### 📊 Monthly Summary
- View monthly working statistics.
- Monitor total hours worked.
- Review work activity over time.
- Get a clearer overview of monthly productivity.

### ⚙️ Settings and Customization
- Configure default working hours.
- Customize scheduled entry and exit times.
- Set the default break duration.
- Personalize the application background.

### 👤 Profile Management
- Manage personal profile information.
- Customize the profile picture.
- Enjoy a more personalized application experience.

### 💾 Local Data Storage
- Store application data locally using SQLite.
- Keep work records and settings directly on the device.
- No Firebase or external database is required.
- Access saved information without depending on an external server.

---

## Technologies Used

The application was developed using the following technologies:

- **Flutter** – Cross-platform mobile application framework.
- **Dart** – Main programming language.
- **SQLite** – Local database for storing work sessions and settings.
- **Android Studio** – Development environment.
- **VS Code** – Source code editing and project management.
- **Git & GitHub** – Version control and source code hosting.

---

## Project Structure

The project follows an organized structure to separate the main application components:

- `lib/models/` – Data models used throughout the application.
- `lib/screens/` – Application screens and user interfaces.
- `lib/services/` – Database management and application services.
- `lib/widgets/` – Reusable UI components.
- `assets/` – Application resources and visual assets.

---

## Getting Started

To run the project locally, make sure you have installed:

- Flutter SDK
- Dart SDK
- Android Studio or Visual Studio Code
- An Android emulator or a physical Android device

### Installation

1. Clone the repository:

   ```bash
   git clone YOUR_REPOSITORY_URL
   ```

2. Open the project folder:

   ```bash
   cd worktime
   ```

3. Install the project dependencies:

   ```bash
   flutter pub get
   ```

4. Run the application:

   ```bash
   flutter run
   ```

### Build APK

To generate an Android APK, run:

```bash
flutter build apk --release
```

The generated APK can be found in:

```text
build/app/outputs/flutter-apk/app-release.apk
```

---

## Project Goal

WorkTime was developed to provide a practical solution for tracking working hours and organizing daily work activity.

The project also represents an opportunity to apply mobile development concepts, Flutter and Dart programming, database integration, application architecture, and user interface design in a real-world application.

---

## Developer

**Developed by Alessandro Alzati**

*WorkTime – Track your hours. Organize your work. Stay productive.*
