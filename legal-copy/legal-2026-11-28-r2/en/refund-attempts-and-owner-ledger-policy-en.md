# Refunds and the Station Owner Ledger

> **Final-year project demo.** Collections and refunds run in a test environment. A "successful" result does not prove that real money was transferred. There is no wallet and no revenue payout for station owners.

This document explains the states of a refund, when the owner can press Retry, and how to read the figures on the "Finance & Refunds" page.

## Quick summary

- A refund has two layers: the **refund obligation** (how much must be refunded) and the **refund attempts** (each time the system tries).
- A failed attempt does not remove the obligation. The refund stays "Pending".
- The owner presses "Retry" when the system allows it. There are no automatic retries.
- Net recorded revenue equals gross recorded revenue minus total refunded. It is not money you can withdraw.

## 1. When a refund obligation is created

1. A driver cancels for a change of mind before the full-refund deadline.
2. A station failure is accepted by the owner, or decided by a ChargeOps administrator in an escalated ticket.
3. The obligation is based only on a valid payment applied to the booking. The system may report "not ready" when the payment does not yet support a refund.

## 2. States

1. A **refund obligation** is either "Pending" (not finished) or "Completed records" (refunded successfully).
2. Each **refund attempt** is in progress, succeeded or failed. You can see attempts in "Refund Attempt History".
3. A failed attempt does not remove the obligation. The refund is still pending.
4. A successful cancellation, an accepted station failure or a closed ticket does not prove the refund is complete.

## 3. Retrying

1. The system makes the first refund attempt automatically.
2. When the previous attempt has clearly failed, the owner of that station can press "Retry".
3. While the previous attempt is still in progress or its result is unknown, Retry is locked to avoid refunding twice.
4. Station staff cannot retry. Administrators do not record money transfers by hand.

## 4. Reading the figures

- **Gross recorded revenue**: package payments collected that match the package price. Short, excess, late or mismatched payments are not counted.
- **Total refunded**: only refunds that succeeded.
- **Pending obligations**: shown separately and not yet deducted from net.
- **Net recorded revenue**: gross recorded revenue minus total refunded, within the same filter.
- The ledger is not a wallet balance and cannot be withdrawn.
- Each booking is recorded for the owner at the time it was booked. If the station changes owner later, past figures do not move to the new owner.

## 5. No double refunds

1. An amount already refunded successfully is never refunded again.
2. Pressing twice or resending a request does not create a second refund.
3. Excess money not applied to a booking is reconciled separately, is not part of the package refund, and is not promised to be returned automatically.
