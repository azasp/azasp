# MyTracker Shortcuts setup

Requires iOS 26 or later for the Messages search action. Install the MyTracker Companion app first so its App Intents appear in Shortcuts.

## A. Historical bank SMS import

This imports the messages that remain available in Messages on this iPhone. Create one Find Message search per bank sender ID if your bank uses different sender IDs (for example, bank short codes can vary by alert type). You can merge the results into the same repeat loop.

1. Open **Shortcuts** > **+** > **New Shortcut** and name it MyTracker - Import Bank History.
2. Add the Messages action **Find Message** (not the Mail app's Find Message action). On iOS 27, use its sender filter to select the exact bank sender ID shown in your alerts. Leave the date filter unset to search all available history for that sender. Turn **Limit** off. If the action asks for full Messages access, allow it.
4. Add **Repeat with Each** over the Find Message result.
5. Inside the repeat, use the Repeat Item's message fields (Message Body, Sender, and Date). Use **Get Details of Messages** or the Repeat Item's magic-variable properties, depending on the options shown by your iOS version.
6. Add the MyTracker app action **Queue SMS**. Map Message Text = Message Body, Sender = Sender, Received At = Date.
7. End the repeat.
8. Add the MyTracker app action **Sync SMS** once, after the loop. It sends recognized messages in batches; unclassified messages remain local.
9. Run the shortcut once and grant Shortcuts full Messages access when prompted.

For very large histories, use a separate date range per run (for example, one year or three months at a time) and sync each batch. This reduces the risk of the Shortcuts run being stopped by memory or execution limits. Compare the imported count with your expected message count before deleting or changing anything in Messages.

For multiple sender IDs, add another Find Message action for each sender and place each result through the same Queue SMS repeat before the final Sync SMS action. Review the result count before uploading. Apple's iOS 26 release notes introduced Find Message and Find Conversation in the Messages action group; iOS 27 further improves Find Message sender filtering.

## B. Automatically import new bank alerts

Create one automation per sender or filter pattern you want to capture.

1. Open **Shortcuts** > **Automation** > **+** > **Message**.
2. Choose the bank sender ID in **Sender**. You can also use **Message Contains** for a stable term present in your bank's alerts. When multiple conditions are set, Apple requires all of them to match.
3. Choose **Run Immediately** (or the equivalent automatic-run option shown by your iOS version).
4. Create a new shortcut for the automation.
5. Add **Get Details of Messages** using **Shortcut Input**, and obtain Content, Sender and Date.
6. Add the MyTracker **Queue SMS** action and map those three values to Message Text, Sender and Received At.
7. Add the MyTracker **Sync SMS** action after Queue SMS.
8. Save the automation and send yourself a test bank alert or wait for a real alert. Confirm that the message appears in MyTracker Companion and the transaction appears in MyTracker after the device has been approved.

## C. Privacy and reliability settings

- On the first run, approve Shortcuts access to Messages.
- If a large historical query stops early, open **Settings > Apps > Shortcuts > Advanced** and enable **Allow Sharing Large Amounts of Data**.
- Do not configure an automation for all personal conversations unless you intend to import those messages. Restrict it to bank sender IDs or a suitable message-content filter.
- If the device is pending approval, SMS stays in the local queue. Approve it in MyTracker, then run **Sync SMS** again.
- If the app has not been opened after import, queued messages remain in the App Group container until the app processes them into SwiftData.

Apple references:
- Communication triggers: https://support.apple.com/guide/shortcuts/apdd711f9dff/ios
- Shortcuts privacy settings: https://support.apple.com/guide/shortcuts/apd961a4fc65/ios
- Shortcuts personal automations: https://support.apple.com/guide/shortcuts/apdfbdbd7123/ios
