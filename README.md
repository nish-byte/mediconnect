
# MediConnect

A full-stack healthcare appointment management application built with Flutter, Node.js, Express and MongoDB, featuring dedicated patient and doctor interfaces, appointment scheduling, payment integration and notifications.

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-339933?logo=nodedotjs&logoColor=white)
![Express](https://img.shields.io/badge/Express-000000?logo=express&logoColor=white)
![MongoDB](https://img.shields.io/badge/MongoDB-47A248?logo=mongodb&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![Razorpay](https://img.shields.io/badge/Razorpay-02042B?logo=razorpay&logoColor=white)

## Overview

MediConnect is an academic software engineering project designed to simplify interactions between patients and healthcare providers through a unified application.

The project combines a Flutter frontend with a REST API backend, database persistence, role-based interfaces and third-party service integrations.

## Features

### Patient Portal

- Patient registration and authentication
- Dedicated patient dashboard
- Doctor discovery and filtering
- Doctor profiles and consultation fees
- Appointment scheduling
- Appointment history and cancellation
- Patient profile management
- Payment integration

### Doctor Portal

- Doctor registration and authentication
- Dedicated doctor dashboard
- Upcoming appointment management
- Patient information
- Consultation notes and prescriptions
- Consultation completion
- Doctor profile management

### Additional Integrations

- Razorpay payment integration
- Firebase Cloud Messaging
- Local notifications
- Local preference storage
- REST API communication

## Technology Stack

| Layer | Technologies |
|---|---|
| Frontend | Flutter, Dart |
| Backend | Node.js, Express.js |
| Database | MongoDB, Mongoose |
| API Communication | HTTP, REST |
| Payments | Razorpay |
| Notifications | Firebase Cloud Messaging, Flutter Local Notifications |
| Local Storage | SharedPreferences |
| Configuration | dotenv |
| Version Control | Git, GitHub |

## System Architecture

```mermaid
flowchart TD
    A[Patient Interface] --> C[Flutter Application]
    B[Doctor Interface] --> C
    C -->|HTTP REST API| D[Node.js and Express]
    D --> E[(MongoDB)]
    C --> F[Razorpay Integration]
    D --> F
    C --> G[Firebase Messaging]
    C --> H[Local Storage and Notifications]
```

## Project Structure

```text
mediconnect/
├── lib/
│   ├── main.dart
│   ├── models.dart
│   ├── theme.dart
│   ├── screens/
│   │   ├── auth_screens.dart
│   │   ├── doctor_screens.dart
│   │   ├── patient_screens.dart
│   │   └── payment_screen.dart
│   └── services/
│       ├── app_service.dart
│       ├── local_store.dart
│       └── notification_service.dart
├── backend/
│   ├── server.js
│   ├── package.json
│   ├── package-lock.json
│   └── .env.example
├── functions/
├── assets/
├── android/
├── ios/
├── test/
├── pubspec.yaml
└── README.md
```

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Node.js 20 or later
- npm
- MongoDB
- Firebase project for messaging configuration
- Razorpay test account for payment integration

### 1. Clone the Repository

```bash
git clone https://github.com/nish-byte/mediconnect.git
cd mediconnect
```

### 2. Configure the Backend

```bash
cd backend
npm ci
cp .env.example .env
```

Configure the environment variables in `.env` using your own development credentials.

Ensure that MongoDB is running and accessible before starting the backend.

```bash
npm start
```

For development with automatic restart:

```bash
npm run dev
```

### 3. Configure the Flutter Application

From the project root:

```bash
flutter pub get
```

Configure the backend URL in the application service according to your development environment and target device.

Configure your own Firebase project and Razorpay test credentials where required.

### 4. Run the Application

```bash
flutter run
```

Platform-specific configuration may be required for Android and iOS.

## Security and Configuration

- Environment files are excluded from version control.
- Backend configuration uses environment variables.
- Generated dependencies, build outputs and runtime logs are excluded.
- Password hashing is implemented on the backend.
- Payment testing should use sandbox credentials.
- Use synthetic patient information during development and demonstrations.

## Project Status

This repository preserves the academic implementation of MediConnect.

It is intended for educational and portfolio purposes. It has not been certified for clinical use, production healthcare deployment or regulatory compliance.

## Learning Outcomes

- Full-stack application development
- Flutter UI development
- REST API design and integration
- MongoDB database integration
- Authentication and session management
- Third-party payment integration
- Push and local notifications
- Environment configuration and version control
