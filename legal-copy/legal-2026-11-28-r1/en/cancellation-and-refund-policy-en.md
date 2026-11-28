# Cancellation and Refund Policy

This document explains when a driver is refunded after cancelling, how the deadline is calculated, and why "cancelled" is not the same as "refunded". Examples use the default settings; each booking's deadlines are shown in its booking details.

## Summary of cases

- Cancel while the booking is "Pending" (not paid yet): no cost.
- Cancel before the full-refund deadline: **100%** of the package price is refunded.
- Cancel after the full-refund deadline but before the check-in deadline: **0%** refund.
- Miss check-in (no-show): **0%** refund.
- Already checked in or charging: cannot cancel; ending early is not refunded.
- Confirmed station failure: **100%** refund through the incident process, not the cancel button.

## 1. The full-refund deadline

1. The full-refund deadline is the **earlier** of: 10 minutes after payment is confirmed, and the booked start time.
2. A cancellation the server receives **before** this deadline is refunded 100%. At or after the deadline, the refund is 0%.
3. Example 1: payment confirmed at 08:58, session starts at 11:00. The deadline is 09:08. Cancelling at 09:07 refunds 100%; at 09:08 it refunds 0%.
4. Example 2: payment confirmed at 10:55, session starts at 11:00. The deadline is 11:00, because the start time comes before 11:05.
5. The deadline is fixed when payment is confirmed. Later changes to system settings do not extend or shorten an existing booking's deadline.
6. There is no 50% refund and no refund for unused minutes.

## 2. Confirming the refund amount again

1. Before cancelling, the app shows how much will be refunded so you can agree.
2. If the amount changes in the meantime (for example, you tap right as the deadline passes), the booking is **not cancelled**. The app shows the new amount and asks you again.
3. The system never cancels at 0% when you have just agreed to 100%.

## 3. Cancelled is not the same as refunded

1. A successful cancellation means the booking is closed and the connector is released.
2. The refund has its own status in the booking details. It may still be in progress after the booking is cancelled.
3. The demo uses a test environment, so "refund succeeded" does not mean real money reached your account.

## 4. Frequently asked questions

**I tapped Cancel before the deadline, but the network was slow and the server received it afterwards. What happens?** Deadlines follow the time the server receives the request, so the refund amount may change. The app will ask you again before cancelling.

**My support ticket is closed. Have I been refunded?** Not necessarily. Check the refund status in the booking details.

**The station is broken. Should I tap Cancel?** No. Send a support ticket in the "Charging Issue" category. Change-of-mind cancellation only refunds within the deadline in section 1.
