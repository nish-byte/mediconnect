# Android appointment notifications

This implementation is configured only for Firebase project `mediconnect-7eebc`.

## Deploy

From the project root:

```bash
flutter pub get
cd functions
npm install
cd ..
firebase login
firebase use mediconnect-7eebc
firebase deploy --only functions,firestore:rules,firestore:indexes --project mediconnect-7eebc
```

Cloud Functions requires the Firebase project's billing plan to support Cloud Functions deployment. Do not deploy with another project selected.

## Test on Android devices

1. Install a fresh build on a physical Android phone for a doctor account and a different physical Android phone for a patient account:

   ```bash
   flutter run
   ```

2. Grant the Android notification permission when prompted. Each user document in Firestore should then contain a non-empty `fcmTokens` array.
3. While the doctor is signed in, use the patient phone to create an appointment. The doctor should receive **New appointment request**.
4. On the doctor phone, open the appointment and tap **Accept**. The patient should receive **Appointment accepted**.
5. Create another appointment and tap **Reject** on the doctor phone. The patient should receive **Appointment rejected**.
6. Tap a notification. MediConnect opens the recipient's appointment list. Repeat once with the app open to confirm the in-app foreground notification is shown.

## Troubleshooting

```bash
firebase functions:log --project mediconnect-7eebc
```

Use this command after an appointment change to inspect backend delivery failures. A device must be signed in and have granted notifications before its token is saved. Logging out removes the current device's token by design.
