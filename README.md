# Contacts Manager – Flutter

An offline-first Contacts Manager application built using Flutter and SQLite.

## Overview

Contacts Manager allows users to manage contacts with local database storage and background synchronization with a remote API.

The application follows an **Offline-First Architecture**, meaning the UI reads contact data from the local SQLite database instead of directly depending on the API.

## Features

- View contacts stored locally.
- Fetch contacts from DummyJSON API.
- Search contacts by name and email.
- Paginated contact listing.
- View individual contact details.
- Create new contacts.
- Update existing contacts.
- Delete contacts using soft deletion.
- Maintain a local synchronization queue.
- Automatically sync pending operations when connectivity is available.
- Retry failed synchronization operations with exponential backoff.

## Tech Stack

- Flutter
- Dart
- SQLite using sqflite
- Riverpod for state management
- HTTP for API communication
- connectivity_plus for network monitoring
- UUID for local contact identifiers
- Equatable for model comparison

## Architecture

The project follows a feature-based architecture.

```text
lib/
├── core/
│   ├── database/
│   ├── di/
│   └── sync/
│
├── features/
│   └── contacts/
│       ├── data/
│       │   ├── models/
│       │   └── datasources/
│       ├── domain/
│       └── presentation/
│
├── app.dart
└── main.dart

test/
├── core/
│   └── sync/
└── features/
    └── contacts/
        └── data/
            ├── models/
            └── datasources/
```

## Offline-First Approach

1. Contacts are stored in the local SQLite database.
2. The UI reads contact information from the local database.
3. Create, update and delete operations are saved locally.
4. Each pending operation is added to the synchronization queue.
5. When internet connectivity becomes available, SyncService processes pending operations.
6. Successful operations are marked as synced.
7. Failed operations are retained and retried using exponential backoff.

## Database Tables

### contacts

Stores contact information, server ID, synchronization status and deletion status.

### sync_queue

Stores pending synchronization operations, including operation type, payload, retry attempts and error details.

## API

The application uses the DummyJSON Users API:

https://dummyjson.com/users

Available endpoints:

- GET `/users` – Fetch users.
- GET `/users/search?q=` – Search users.
- POST `/users/add` – Create user.
- PUT `/users/{id}` – Update user.
- DELETE `/users/{id}` – Delete user.

**Note:** DummyJSON simulates create, update and delete operations. These operations are not permanently stored on its server. The local SQLite database remains the application's source of truth.

## Setup Instructions

### Requirements

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android Emulator or physical Android device

### Installation

Clone the repository:

```bash
git clone https://github.com/buildsbyaryan/Contacts-Manager.git
```

Open the project directory:

```bash
cd contacts_manager
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

## Running Tests

Run all tests:

```bash
flutter test
```

Check code quality:

```bash
flutter analyze
```

## Building APK

Generate a release APK:

```bash
flutter build apk --release
```

APK output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Future Improvements

- Better synchronization conflict resolution.
- Background synchronization.
- Improved error handling and logging.
- Additional automated integration tests.

## Author

Aryan Sharma

## License

This project was developed as part of a Flutter Software Developer Internship assignment.
