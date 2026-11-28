# Station Owner License and Operation Agreement

> **Final-year project demo.** License fees are paid outside the platform. Driver payments and refunds run in a test environment, with no real money. The demo has no revenue payout for station owners.

This is an agreement between ChargeOps and the **station owner**. A license is a subscription to use the ChargeOps software for **one station**. It is not a business permit and does not certify that your equipment is safe.

## Quick summary

- Each station needs a valid license to appear in search and accept new bookings.
- The fee is 500,000 VND per station per month or 5,000,000 VND per station per year, paid outside the platform. ChargeOps takes no commission on charging payments.
- An expired license does not cancel bookings already sold. You must still serve them.
- When a station failure is confirmed, the driver gets a 100% refund of the package price, and the refund is deducted in the station's reconciliation ledger.
- Reply to drivers' support tickets within 24 hours. After that, the driver can escalate the ticket to a ChargeOps administrator.

## 1. Eligibility

1. You are an individual or organisation with the legal right to operate the site and the chargers you register on ChargeOps.
2. You are responsible for the site's legal status, electrical safety, fire safety and local technical regulations.

## 2. License fees

1. Monthly plan: 500,000 VND per station per month. Annual plan: 5,000,000 VND per station per year.
2. You pay the fee outside the platform. A ChargeOps administrator records the license term in the system, and you can follow it on the "License" page.
3. A monthly term lasts exactly one calendar month and an annual term exactly one calendar year, in Vietnam time. The license stops being valid at the exact expiry time shown on the term.
4. A renewal creates a new term that follows the current one; the old term is not edited. Each term keeps the plan and fee from when it was created. See the "Station License Validity, Renewal, and Suspension Policy" for details.
5. License fees are completely separate from drivers' charging payments. ChargeOps charges no commission or per-booking fee.

## 3. When a station accepts new bookings

A station appears in search and accepts new bookings only when all of these are true:

- the station is approved and active;
- the license is valid, meaning it has started and has not yet expired;
- at least one charger is activated with a connector available;
- opening hours and rates cover the whole time range the driver picks, and the connector is free during that time.

## 4. When a license expires or is suspended

1. The station is hidden from search and stops accepting new bookings. You can still manage the station and its data as usual.
2. Confirmed bookings are **not** cancelled or refunded automatically, and you must still serve them. Sessions in progress continue. Bookings waiting for payment can still be paid within their 10-minute hold.
3. Suspension does not pause the term: the license keeps running and expires on schedule.
4. If the station cannot serve bookings already sold, handle it as a station failure (section 7).

## 5. Prices and opening hours

1. You set per-kWh rates for each time period, and the opening hours, on the "Pricing & Hours" page.
2. Drivers pay a time-package price. The system multiplies connector power × hours × a 0.62 factor to estimate energy, multiplies that by the rate for the period, then rounds to the nearest 1,000 VND. The 0.62 factor is a demo assumption that has not been calibrated against real data.
3. Rate changes apply only to new bookings. Bookings already sold keep their price.
4. ChargeOps adds no fee on top of your price.

## 6. Equipment and QR codes

1. Keep chargers and connectors in working order. When something goes wrong, update the status on the "Chargers" page straight away so the system stops selling time on that connector.
2. Put up the correct QR code for each connector and never swap codes between connectors.
3. Before planned maintenance, the system checks the bookings already sold on that connector. Emergencies are recorded separately, with a reason and the list of affected bookings.

## 7. Station failures and refunds

1. Drivers report incidents with support tickets. You see them on the "Support" page.
2. Station staff can record the technical condition, but **you decide whether it is a station failure**.
3. Reply within **24 hours** of the driver's last message. After that, or if the driver disagrees with a "not a station failure" conclusion, the driver can escalate the ticket to a ChargeOps administrator. You can still accept a station failure after escalation.
4. When you accept a station failure, or an administrator decides there was one in an escalated ticket (even if you disagree), the driver gets a **100% refund of the package price**. This applies even if the failure happened mid-session or after the booking was marked as a no-show.
5. Each booking is refunded at most once. The refund is deducted in the station's reconciliation ledger.
6. The system makes the first refund attempt automatically. If it fails, you can press "Retry" on the "Finance & Refunds" page when the system allows it. There are no automatic retries.
7. A closed ticket does not mean the driver has been refunded.

## 8. Station staff

1. You invite staff on the "Staff" page and assign them to specific stations. Staff only work at the stations they are assigned to, while the assignment is active.
2. Staff cannot see amounts, revenue or payment details. They do not manage licenses and do not decide or retry refunds.
3. Do not let staff use your owner account. See "Station Staff: Permissions and Limits" for details.

## 9. The ledger is not a wallet

1. The "Finance & Refunds" page shows **Gross recorded revenue** (package payments validly collected), **Total refunded** (successful refunds), **Pending obligations** (refunds owed but not finished) and **Net recorded revenue**, which is gross minus total refunded.
2. This is a reconciliation ledger, not a withdrawable balance. The demo has no revenue payout for station owners.

## 10. Changes to this agreement

1. The version and update date are shown at the top of this document.
2. Existing license terms and bookings keep the conditions fixed when they were created.
