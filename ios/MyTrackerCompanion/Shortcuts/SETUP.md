# MyTracker Shortcuts setup

Install MyTracker Companion first so its **Queue SMS** and **Sync SMS** App Intents appear in the Shortcuts action picker. This design writes directly to the app's SwiftData store and does not require an App Group.

## A. Historical bank SMS import

This imports messages that remain available in Messages on this iPhone. Create one Find Message search per bank sender ID if your bank uses different sender IDs.

1. Open **Shortcuts** > **+** > **New Shortcut** and name it **MyTracker - Import Bank History**.
2. Add the Messages action **Find Message**. On iOS 27, use its sender filter to select the exact bank sender ID shown in your alerts. Leave the date filter unset to search all available history for that sender. Turn **Limit** off if available and allow Messages access when prompted.
3. Add **Repeat with Each** over the Find Message result.
4. Inside the repeat, use the Repeat Item's message fields (Message Body, Sender, and Date). Use **Get Details of Messages** or the Repeat Item's magic-variable properties, depending on your iOS version.
5. Add the MyTracker app action **Queue SMS**. Map Message Text = Message Body, Sender = Sender, Received At = Date.
6. End the repeat.
7. Add the MyTracker app action **Sync SMS** once, after the loop.
8. Run the shortcut once and grant Shortcuts access to Messages when prompted.

For very large histories, use date batches (for example, one year or three months at a time) to reduce the risk of a Shortcuts run being stopped. Compare the imported count with your expected message count before deleting or changing anything in Messages.

For multiple sender IDs, add another Find Message action for each sender and process each result through its own Repeat with Each loop. Run Sync SMS after all loops complete.

## B. Automatically import new bank alerts

Create one automation per sender or filter pattern you want to capture.

1. Open **Shortcuts** > **Automation** > **+** > **Message**.
2. Choose the bank sender ID in **Sender**. You can also use **Message Contains** for a stable term present in your bank's alerts. When multiple conditions are set, Apple requires all of them to match.
3. Choose **Run Immediately** (or the equivalent automatic-run option shown by your iOS version).
4. Create a new shortcut for the automation.
5. Add **Get Details of Messages** using **Shortcut Input**, and obtain Content, Sender and Date.
6. Add the MyTracker **Queue SMS** action and map those three values to Message Text, Sender and Received At.
7. Add the MyTracker **Sync SMS** action after Queue SMS.
8. Save the automation. Test it with a real bank alert and confirm that the message appears in MyTracker Companion and the transaction appears in MyTracker after the device is approved.

## C. Privacy and reliability settings

- On the first run, approve Shortcuts access to Messages.
- If a large historical query stops early, open **Settings > Apps > Shortcuts > Advanced** and enable **Allow Sharing Large Amounts of Data**, if shown by your iOS version.
- Do not configure an automation for all personal conversations unless you intend to import those messages. Restrict it to bank sender IDs or suitable message-content filters.
- If the device is pending approval, SMS stays in the local store. Approve it in MyTracker, then run **Sync SMS** again.
- Unclassified messages remain on the iPhone and are not uploaded.

Apple references:
- Communication triggers: https://support.apple.com/guide/shortcuts/apdd711f9dff/ios
- Shortcuts privacy settings: https://support.apple.com/guide/shortcuts/apd961a4fc65/ios
- Shortcuts personal automations: https://support.apple.com/guide/shortcuts/apdfbdbd7123/ios
