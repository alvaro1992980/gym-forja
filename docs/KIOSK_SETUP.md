# Kiosk tablet setup

The kiosk is an Android tablet at the gym entrance that shows the rotating check-in QR
(PLAN 9.4). Tested on a Galaxy Tab S6 Lite (2026-12-01).

## Once, on the tablet

1. **Turn Samsung DeX off.** In DeX the app opens in a small window and ignores full screen
   and portrait: pull down the quick panel and tap **DeX** until it is off.
2. **Keep it plugged in.** The kiosk keeps the screen on.
3. Connect it to the gym Wi-Fi.
4. Install the app and log in with a **KIOSK** account (Más → Personal → Nuevo, role Kiosko).
   The app does not ask a kiosk for notification permission.
5. **Pin the screen** so nobody can leave the app: turn on app pinning in Ajustes →
   Seguridad y privacidad → Más ajustes de seguridad → **Fijar aplicaciones** (names vary
   between One UI versions), then open the recent apps, tap the app's icon and choose
   **Fijar esta app**. To unpin, hold Back and Recent apps together.

## What you should see

- Gym name, clock, a large QR and a bar that empties every 30 s.
- Without network, or with the server down: **"Sin conexión · Reintentando…"**, never an old
  QR. It recovers by itself within seconds.

## Leaving kiosk mode

Hold the logo for 5 seconds and enter an admin's phone and password.
