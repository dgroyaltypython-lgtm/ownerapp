# RR DigitalForge Owner — Android APK

Native Flutter Android app with a desktop-style responsive owner workspace. On larger Android tablets, navigation switches to a side rail; on phones it uses a bottom navigation bar.

## Features

- Owner/admin sign-in using the same username and password as the existing RR DigitalForge CRM.
- Signed mobile bearer session, stored using Android encrypted secure storage.
- Overview dashboard for leads, ticket counts, live technicians, project value, receipts collected and outstanding amount.
- Service-ticket list with search/status filters.
- Ticket CRUD: create, read, edit, delete; priority, assignment, client details, status and status reasons.
- Per-ticket technician QR display and QR regenerate/revoke action.
- Client tracking URL and WhatsApp click-to-chat message.
- Technician live map with current coordinates, ticket/client/technician names, status/reason and open-in-Google-Maps shortcut. Map refreshes every 8 seconds.
- Lead CRUD with project amount, amount received, work status, payment mode and calculated outstanding balance.
- Company profile editing for the details used by generated receipts and letterhead in the original web CRM.

The original Chrome desktop CRM remains available and continues to provide its full PDF receipt, letterhead, CSV/PDF report and other existing web features. The Owner APK is an additional responsive control centre connected to the same PythonAnywhere Flask + SQLite backend. On wide Android tablets it switches to a desktop-style navigation rail and wider dashboard layout. It connects to the same backend/database; it does not replace the existing Windows/Chrome CRM. The full web CRM remains the place for PDF receipts, letterhead and detailed PDF/CSV report exports.

## Backend required

Install the matching backend project from `RR_DigitalForge_CRM_MOBILE_API.zip`. It adds a signed bearer-token API at `/api/mobile/owner/*` while reusing the existing RR DigitalForge SQLite database. No MongoDB service is required for the deployed SQLite edition. Do not point the APK at an older CRM version that does not contain `app/mobile_api.py`.

Set a persistent, long-random `FLASK_SECRET_KEY` on the backend before first production use. The signed mobile owner token depends on this key and expires after 14 days. Changing the key signs out existing mobile sessions.

## Configure

1. Deploy the CRM behind a valid HTTPS URL reachable from your owner Android device.
2. Open the APK and enter that HTTPS server URL.
3. Sign in using the existing CRM administrator credentials (role `admin` or `owner`).
4. Use the dashboard, tickets, leads/payments and live map modules.

Do not use a public or shared Wi-Fi plain HTTP endpoint. Production app requests require HTTPS; cleartext HTTP is disabled in the Android manifest. `127.0.0.1` and `10.0.2.2` are accepted only for local/emulator testing.

## Build with Codemagic

This folder contains a self-contained `codemagic.yaml`. Push the contents of this folder to its own Git repository, add the repository in Codemagic as a Flutter project, and start **RR DigitalForge rrdf_owner Android APK**. The workflow generates a native Android project using the selected Flutter SDK, applies the app manifest, sets Android min SDK 24, restores a known-good test file, runs dependencies, analyzer and Flutter tests, and builds a release APK.

No email publishing recipients are configured, so the YAML does not require email addresses. Test/sideload builds can be built without uploading a Play Store keystore. Configure signing credentials separately for store distribution.

For local generation of Android platform files, run `prepare_android.bat`, then:

```powershell
flutter pub get
flutter analyze
flutter build apk --release
```


## RR DigitalForge PythonAnywhere deployment

The first-run CRM URL is prefilled as `https://rrdigitalforge.pythonanywhere.com`. The Owner app talks to the deployed Flask API over HTTPS. It does not connect directly to SQLite; all reads and writes go through authenticated `/api/mobile/owner/*` endpoints.

Sign in using the existing CRM administrator account (role `admin` or `owner`). The mobile token is stored in Android secure storage and is valid for 14 days. If the Flask `FLASK_SECRET_KEY` changes, sign in again.

## Owner app online test sequence

1. Install the release APK.
2. Confirm the prefilled CRM URL is `https://rrdigitalforge.pythonanywhere.com`.
3. Sign in with the existing CRM administrator username and password.
4. Confirm the Overview dashboard loads.
5. Open Service Tickets and confirm existing tickets appear.
6. Open Leads & Payments and confirm existing leads appear.
7. Open Live Technicians. This list shows only technicians whose GPS sharing is active and whose last location update is recent. Keep the Technician APK sharing GPS during this test.
8. Open Company Profile and confirm the saved brand name is `RR DigitalForge` (without LLP).

The Owner API routes used by this app are: `/api/mobile/owner/login`, `/me`, `/dashboard`, `/tickets`, `/technicians/live`, `/leads`, and `/company`. All protected calls use the bearer token returned by login.


## Owner build analyzer fix

The Live Technicians map widget has been reformatted and its unmatched parenthesis corrected. The project includes a valid `test/widget_test.dart`; the Codemagic workflow writes the same deterministic test after Android platform generation so Flutter's generated starter test cannot introduce a missing `material_ui` import or a nonexistent `MyApp` reference. Informational deprecation notices from the installed Flutter SDK are non-fatal under the configured analyzer flags.
