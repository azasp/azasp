# MyTracker iOS Companion

A native SwiftUI companion for importing bank SMS into the existing MyTracker Supabase project.

## What it does

- iOS 26+ SwiftUI app with a local SwiftData message history.
- App Intents exposed to Apple Shortcuts: **Queue SMS** and **Sync SMS**.
- App Intents write directly to the app's SwiftData store. No App Group entitlement is required.
- iOS Keychain stores the device credential returned by the one-time pairing endpoint.
- Reuses the deployed `device-enrollment` and `sms-import` Supabase Edge Functions.
- Sends batches of up to 250 classified messages per request.
- Keeps unclassified SMS bodies on-device; they are not uploaded.
- Exports local message history to CSV.

## iOS and Messages permissions

Third-party iOS apps do not have general-purpose direct access to the Messages database. MyTracker uses Apple's user-authorized Shortcuts actions as the bridge:

- Historical import uses the Messages **Find Message** action available in iOS 26+ Shortcuts.
- New-message import uses a Shortcuts **Message** personal automation.
- The **Queue SMS** App Intent saves each message directly into the same SwiftData store shown by the app.
- The **Sync SMS** App Intent checks device approval and uploads recognized alerts.

The app does not read Messages on its own or bypass Apple's permission prompts. Restrict automations to bank sender IDs or suitable message-content filters.

## Build and sign

1. Open `MyTrackerCompanion.xcodeproj` in Xcode 26 or later on a Mac.
2. Copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig`. The example contains the project's HTTPS URL and **publishable** key. Do not add a Supabase service-role key or secret key.
3. Select your Apple Account's Personal Team in Xcode Signing & Capabilities.
4. Build for a connected iPhone or archive for your own development use.

No App Group, shared keychain group, paid Apple Developer membership, or App Store Connect record is required for the personal sideload route. Free-account provisioning is temporary and must be refreshed periodically. TestFlight distribution still requires paid Apple Developer Program membership.

## Install on Windows using AltStore

The repository's GitHub Actions workflow creates an **unsigned device IPA** artifact. It is not ready to install directly: AltStore/AltServer must sign it with your own Apple Account.

1. Download `MyTrackerCompanion-unsigned.ipa` from the latest successful **iOS Companion Build** workflow run.
2. Install AltStore Classic on your iPhone using the official Windows guide: https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows
3. Keep AltServer running on your Windows PC. Connect the iPhone by USB for initial setup, and trust the computer if prompted.
4. Open AltStore on the iPhone, go to **My Apps**, tap **+**, and select the downloaded IPA (transfer it to the iPhone first, for example through iCloud Drive or Files).
5. Allow AltStore to sign and install the app with your free Apple Account. Enable Developer Mode if iOS requests it, then trust the developer profile in iPhone Settings if prompted.
6. Refresh the app from AltStore before its seven-day signing period expires. AltServer and AltStore need to be able to communicate for refreshes.

AltStore installation depends on Apple's current free-account signing limits and may require refreshing the app every seven days. This route is for personal use, not public distribution. Never share your Apple Account password or a signing certificate.

## Pair this iPhone

1. Open the MyTracker web app and go to Family Devices / device management.
2. Create a one-time iPhone pairing code.
3. In MyTracker Companion > Setup, enter the code and tap **Pair iPhone**.
4. The device is registered as pending approval. An administrator must approve it in the MyTracker web app.
5. Return to the app and tap **Refresh approval status**. It should show Approved.

The app stores the device secret in Keychain with device-only accessibility. It never writes that secret to the SMS export.

## Sync behavior

- Shortcuts calls **Queue SMS** for each selected or newly received bank message.
- The App Intent saves it immediately to the local SwiftData store; the app does not have to be open.
- Shortcuts calls **Sync SMS** after a historical batch or new-message trigger.
- If the phone is not approved or the network is unavailable, messages remain pending locally for a later sync.
- The existing Supabase `sms-import` function parses message bodies transiently and stores transaction/event metadata, not original message bodies.

## Shortcuts instructions

See [Shortcuts setup](Shortcuts/SETUP.md) for history import and automatic new-message automation.

## Security notes

The Supabase publishable key is intended for client applications. The device secret is issued by the existing pairing endpoint and stored in iOS Keychain. Do not use a Supabase service-role key in the iOS app, a Shortcut, or the repository.
