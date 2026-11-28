# ChargeOps Data Privacy Policy

> **Final-year project demo.** ChargeOps is a student project, not a commercial service. Payments run in a test environment and ChargeOps does not collect your bank card number.

This policy explains what data ChargeOps collects when you use the driver app or the management console, why we use it, who can see it and what rights you have. The ChargeOps project team is responsible for this data. You can contact us through a support ticket in the app.

## Quick summary

- We only collect what we need for accounts, bookings, check-in and support.
- We do not sell data and we do not use advertising or behaviour-tracking tools.
- Location is only used to find nearby stations and get directions; it is not saved to your profile.
- The camera is only used to scan check-in QR codes and, if you want, to take a profile photo.
- You can edit your name, phone number and profile photo yourself in Profile. To delete your account, send a support ticket in the "Account" category.

## 1. Data we collect

1. **Account**: email, name, phone number, role (driver, station owner, station staff, administrator) and account status.
2. **Password**: managed by the Keycloak sign-in system. The ChargeOps application server never receives or stores your password.
3. **Profile photo** (optional): a photo you take or pick from your gallery.
4. **Bookings**: station, connector, time range, fixed price, check-in and charging-session history.
5. **Payments and refunds**: amount, status and reference. For test bank transfers, the system stores the transaction notice sent by the payment provider (including the transfer description and the original notice data) for reconciliation.
6. **Support tickets**: what you send, the conversation with the station and the outcome.
7. **Location** (when you allow it): coordinates sent with a nearby-station search.
8. **Technical logs**: the server records the time, IP address and path of requests to operate the service and investigate errors.
9. **Questions to the AI assistant** (station owners only): what you ask and your conversation history with the assistant in the management console.

## 2. How we use data

- To sign you in and apply role-based permissions.
- To create, pay for and cancel bookings, calculate refunds and reconcile payments.
- To send you booking notification emails.
- To handle support tickets and complaints.
- We do not use data for advertising and we do not sell it to anyone.

## 3. Who can see your data

1. **You**: your own bookings, refunds and support tickets.
2. **Station owners**: bookings, payments and support tickets at their stations, plus the information needed to serve you and handle complaints.
3. **Station staff**: only operational data and support tickets for the stations they are assigned to. Staff cannot see amounts, revenue or payment details.
4. **ChargeOps administrators**: the data needed for administration, support and complaint handling.
5. The server checks permissions on every request; access does not rely on the screen hiding things.

## 4. Third-party services

- **Keycloak** (run by ChargeOps): sign-in. If you sign in with Google, Google handles your sign-in information under Google's own policy.
- **Cloudflare**: routes connections to our server and serves the Driver web app and the management console.
- **Vercel**: hosts and serves the chargeops.online website.
- **Google Fonts**: the management console loads its fonts from Google, so Google receives your IP address when you open the console.
- **ImageKit**: stores profile photos.
- **Hostinger**: sends notification emails.
- **SePay** (test environment): processes test bank transfers and receives the amount and reference of each test transaction.
- **OpenStreetMap and CARTO**: provide map tiles. They receive your IP address and the map area you are viewing.
- **Mapbox**: when you ask for directions, your current location and the station's location are sent directly from your device to Mapbox to calculate the route.
- **Dify** (station owners' AI assistant only): your question and an internal user ID (not your email or name) are sent to the Dify Cloud service. Dify keeps the conversation history and passes the question to an AI model provider to generate the answer. ChargeOps does not attach your booking or payment data to the question. Do not type personal or payment details into the assistant.
- **External AI apps that a station owner connects** (MCP): if a station owner authorises an AI app to connect to their ChargeOps account, that app can read the station's operational data within the permissions the owner granted, and handles it under that app's own policy.

## 5. Location and camera

1. The app only asks for location when you look for nearby stations or ask for directions. Coordinates are not saved to your profile, but they may appear temporarily in the server's technical logs.
2. When you scan a check-in QR code, only the code's content is sent to the server, never the image.
3. The camera is also used for your profile photo, if you choose to take one.
4. You can turn off location and camera permissions in your device settings. You can still find stations in the list or on the map, but you need the camera to scan a check-in code.

## 6. How we protect data

1. Connections between the app and the server use HTTPS.
2. The server checks access by role and by assigned station.
3. No system is completely secure. If you suspect someone has accessed your account, change your password and tell us through a support ticket.

## 7. How long we keep data

1. Data is kept while your account exists.
2. The demo has no automatic schedule for deleting old data.
3. Booking, payment and refund history is kept for reconciliation and complaint handling.

## 8. Your rights

1. View your bookings, refunds and support tickets in the app.
2. Edit your name, phone number and profile photo in Profile.
3. Change your password through the sign-in account page linked from Profile.
4. Ask for your account to be deleted with a support ticket in the "Account" category. The demo has no self-service delete button and does not permanently erase data: an administrator sets the account to inactive, and your booking, payment and refund history is kept for reconciliation (section 7).

## 9. Changes to this policy

The version and update date are shown at the top of this document.
