# Booking and Payment Policy

> **Final-year project demo.** Payments run in a test environment (SePay Test Mode or the built-in simulator). The system blocks connections to real payment environments, so no real money is transferred.

This document explains the package price, the 10-minute hold, when a booking is confirmed, and how short, excess or late payments are handled. Examples use the default settings and Vietnam time.

## Quick summary

- Prepay the full time-package price. No deposit, no wallet top-up, no fee or commission.
- A booking is held for **10 minutes from when you tap Book**. Retrying payment does not add time.
- A booking is only secured once the app shows "Confirmed".
- Short, excess, late or mismatched payments are reconciled separately.

## 1. The package price

1. You buy the use of one connector for a period of time. The package price is not an invoice based on measured kWh.
2. Viewing a price does not hold the connector or the price. When you tap Book, the system recalculates the price. If the price or policy has changed since you viewed it, you must agree again.
3. When the booking is created, its price is fixed for that booking.
4. The station owner's license fee is a separate matter between the owner and ChargeOps and is not added to your price.

## 2. The 10-minute hold

1. A new booking shows "Pending" and is held for 10 minutes from creation.
2. Generating a new payment code or retrying payment does not extend this hold.
3. Example: created at 08:50, so the hold ends at 09:00. A payment confirmed at 08:59 is in time; at 09:00 the hold has expired.
4. If payment is not confirmed in time, the booking becomes "Hold expired" and the connector is released.

## 3. When a booking is confirmed

1. A booking becomes "Confirmed" when the system receives a valid payment: the right amount, the right reference and within the hold.
2. A payment provider's success page, or returning to the app, does not prove the booking is confirmed. Check the status in the app.
3. The first confirmation time is recorded, and the full-refund deadline for cancellation is calculated from it. Repeated notices do not reset these times.

## 4. Short, excess, late or mismatched payments

1. Several short payments are not added up to confirm a booking.
2. An excess payment is not trimmed to confirm a booking.
3. A mismatched or late payment is stored for separate reconciliation and does not reactivate an expired or cancelled booking.
4. A repeated notice for the same transaction is not counted twice. Two transfers with different references are two separate payments.
5. Example: a 120,000 VND booking has been paid correctly, then another 120,000 VND arrives. The second payment is not applied to the booking; it is reconciled separately and there is no promise of an automatic return.

## 5. Two different 10-minute deadlines

1. The **payment hold** starts when you **tap Book**: if it runs out, the booking expires.
2. The **full-refund deadline** starts when **payment is confirmed**, and is never later than the start time.
3. Example: created at 08:50, confirmed at 08:58, starting at 11:00. The hold ends at 09:00. The full-refund deadline is 09:08. The two are never added together.
