import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import vm from "node:vm";
import test from "node:test";

const source = await readFile(new URL("../assets/js/modules/expenses.js", import.meta.url), "utf8");
const sandbox = {};
sandbox.globalThis = sandbox;
vm.runInNewContext(
  source + "\nglobalThis.__imazingTest = { exParseImazingCSV, exImazingRecord, exParseImazingBankMessage, exImazingRegisteredDevices, exImazingDeviceOptionLabel };",
  sandbox,
  { filename: "expenses.js" }
);
const parser = sandbox.__imazingTest;

test("parses iMazing comma CSV with quoted commas and message text", () => {
  const rows = parser.exParseImazingCSV(
    'Chat Session,Sender,Sent Date,Text,Service Type\r\n"Bank, Alerts",HDFCBK,"27/11/2026 12:15 PM","Your account is debited for INR 500.00 at ZOMATO.",SMS\r\n'
  );
  assert.equal(rows.length, 1);
  assert.equal(rows[0].chat_session, "Bank, Alerts");
  const item = parser.exImazingRecord(rows[0], 0);
  assert.equal(item.sender, "HDFCBK");
  assert.equal(item.date, "2026-11-27");
  assert.equal(item.eventKind, "expense_debit");
  assert.equal(item.amount, 500);
  assert.equal(item.selectedType, "expense");
});

test("accepts semicolon and tab separated exports", () => {
  const semicolon = parser.exParseImazingCSV(
    'Chat Session;Sender;Date;Text\r\nBank;SBIBNK;2026-11-28 13:12:00;"INR 100.00 credited to your account"\r\n'
  );
  assert.equal(semicolon.length, 1);
  assert.equal(parser.exImazingRecord(semicolon[0], 0).eventKind, "income_credit");

  const tab = parser.exParseImazingCSV(
    'Chat Session\tSender\tDate\tText\nBank\tICICIB\t2026-11-28\t"Rs. 750 debited from your account"\n'
  );
  assert.equal(tab.length, 1);
  assert.equal(parser.exImazingRecord(tab[0], 0).amount, 750);
});

test("flags ambiguous amounts for manual debit or credit review", () => {
  const parsed = parser.exParseImazingBankMessage("Your bank statement amount is Rs. 250.00.");
  assert.equal(parsed.eventKind, "needs_review");
  assert.equal(parsed.amount, 250);
});

test("excludes credit-card repayment notices from ordinary expense import", () => {
  const parsed = parser.exParseImazingBankMessage(
    "Your payment of INR 1,000.00 has been successfully processed and will be credited to your credit card."
  );
  assert.equal(parsed.eventKind, "card_payment");
});

test("excludes messages sent from the iPhone", () => {
  const rows = parser.exParseImazingCSV(
    'Chat Session,Sender,Date,Text\nBank,You,2026-11-28,"INR 500 debited from account"\n'
  );
  const item = parser.exImazingRecord(rows[0], 0);
  assert.equal(item.eventKind, "outgoing");
  assert.equal(item.selectedType, "");
});


test("builds import options from any number of registered devices, not fixed iPhone slots", () => {
  const devices = parser.exImazingRegisteredDevices([
    { id: "device-1", device_identifier: "Personal iPhone", device_type: "iphone", status: "approved" },
    { id: "device-2", device_identifier: "Family iPad", device_type: "ipad", status: "pending_approval" },
    { id: "device-3", device_identifier: "Android Backup", device_type: "android", status: "suspended" },
    { device_identifier: "Invalid row", device_type: "iphone", status: "approved" },
    null
  ]);
  assert.equal(devices.length, 3);
  assert.deepEqual(
    devices.map(parser.exImazingDeviceOptionLabel),
    [
      "Personal iPhone · iPhone · Approved",
      "Family iPad · iPad · Pending Approval",
      "Android Backup · Android · Suspended"
    ]
  );
});

test("returns an empty device list when no family devices are registered", () => {
  assert.equal(parser.exImazingRegisteredDevices([]).length, 0);
  assert.equal(parser.exImazingRegisteredDevices(null).length, 0);
});
