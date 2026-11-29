# MyTracker iOS Companion

A native SwiftUI companion for importing bank SMS into the existing MyTracker Supabase project.

## What it does

- iOS 26+ SwiftUI app with local SwiftData message history.
- App Intents exposed to Apple Shortcuts: **Queue SMS** and **Sync SMS**.
- iOS App Group queue lets Shortcuts store messages without opening the app.
- iOS Keychain stores the device credential returned by the existing one-time pairing endpoint.
- Reuses the deployed device-enrollment and sms-import Supabase Edge Functions.
- Sends batches of up to 250 classified messages per request.
- Keeps unclassified SMS bodies on-device; they are not uploaded.
- Exports local message history to CSV.

## Important iOS limitation

Third-party iOS apps do not have general-purpose direct access to the Messages database. MyTracker uses Shortcuts as the user-authorized bridge:

- Historical import uses the Messages **Find Messages** action available in iOS 26+ Shortcuts.
- New-message import uses a Shortcuts **Message** personal automation.
- The app's App Intents queue and synchronize messages; they do not bypass Apple's Messages permission prompts.

Apple's Message automation trigger supports sender and message-content conditions. Apple documents that communication trigger here: https://support.apple.com/guide/shortcuts/apdd711f9dff/ios. Shortcuts can require explicit data access permission and can allow large-data sharing in Settings > Apps > Shortcuts > Advanced.

## Configure the Xcode project

1. Open MyTrackerCompanion.xcodeproj in Xcode 26 or later.
2. Copy Config/Secrets.example.xcconfig to Config/Secrets.xcconfig. The example already contains this MyTracker project's HTTPS URL and **publishable** key. Do not add a service_role key or any Supabase secret to this file.
3. In Apple Developer > Certificates, Identifiers & Profiles, register the App ID com.azasp.mytracker.companion (or change the bundle identifier in Config/Base.xcconfig).
4. Register the App Group group.com.azasp.mytracker. If you change it, update both MyTracker.entitlements and Config/Base.xcconfig.
5. In Xcode, choose your Apple Development Team under Signing & Capabilities. Ensure the App Groups capability contains the registered group.
6. Build and run on an iPhone running iOS 26 or later. The simulator is useful for UI tests, but real Messages and Shortcuts imports must be tested on a physical iPhone.

The App Group entitlement must be registered for the same Apple Developer Team used to sign the app. The publishable Supabase key is intended for client applications and is protected by the existing Edge Function's pairing and device-approval checks.

## Pair the iPhone

1. Open the MyTracker web app and go to the Family Devices / device management area.
2. Create a one-time iPhone pairing code.
3. In MyTracker Companion > Setup, enter the code and tap **Pair iPhone**.
4. The device is registered as pending approval. An administrator must approve it in the MyTracker web app.
5. Return to the app and tap **Refresh approval status**. It should show Approved.

The app stores the device secret in Keychain with device-only accessibility. It never writes that secret to the SMS queue or CSV export.

## Sync behavior

- Shortcuts calls **Queue SMS** to append the message to the App Group inbox.
- Shortcuts calls **Sync SMS** after the loop or after a new-message trigger. That action checks the device approval state and uploads recognized alerts in batches.
- If the phone is not approved or the network is unavailable, messages remain queued locally for a later retry.
- When the app is opened, it imports the shared queue into SwiftData and attempts to sync any remaining recognized transactions.
- The existing Supabase sms-import function parses the message body transiently, stores event metadata and creates transaction records; it returns message_bodies_stored: false. Raw message bodies remain in local SwiftData.

## Build locally

~~~bash
cd ios/MyTrackerCompanion
cp Config/Secrets.example.xcconfig Config/Secrets.xcconfig
open MyTrackerCompanion.xcodeproj
~~~

To build the simulator target from a Mac:

~~~bash
xcodebuild -project MyTrackerCompanion.xcodeproj \
  -scheme MyTrackerCompanion \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
~~~

## TestFlight

TestFlight distribution cannot be completed from this repository alone. It requires an Apple Developer Program team, a registered App ID and App Group, App Store Connect access, a signing profile, and a release archive. After these are configured in Xcode, choose **Product > Archive**, then distribute the archive to App Store Connect / TestFlight.

Before App Store Connect upload, add a 1024×1024 app icon asset and complete the App Store privacy details. No IPA or TestFlight build is claimed by this source-only change.
