# 0014: Push notifications

Date: 2026-12-16. Status: accepted.

## Decision

Every in-app notification and every chat message also goes to the person's phone, or browser in the web demo, through
Firebase Cloud Messaging (free). The Firebase project belongs to BrickBytes' Google account. Android and the web come
first; iOS follows once the Apple developer account exists (APNs key uploaded to Firebase, no code change). A chat push
shows the sender and the message text, like WhatsApp; each person can turn chat pushes off, or keep them and hide the
text ("New message" only), in Notification settings.

## How

- The app turns push on from the home screen once setup is done: it asks to show notifications, then saves the
  install's token with `register_push_token()` (at most 10 per person in `private.push_tokens`; a token moves to
  whoever signs in on that phone). Signing out deletes the token with Firebase, so the old account's pushes stop.
- Triggers on `notifications` and `messages` add rows to `private.push_queue`, only for people with a token, following
  the `chat_message` and `message_preview` switches in `notification_settings`. The bell's rules (`private.notify()`:
  switches per kind, repeats collapsed, 20 a day) apply to pushes too, because a push follows a notification.
- A statement trigger on the queue calls the `send-push` Edge Function through pg_net (and pg_cron every minute while
  anything waits). The function takes rows with `claim_pushes()` (two runs never take the same row), writes the text in
  the person's language (`supabase/functions/send-push/messages.ts`, the same words as the app), signs in to Google
  with the service account and sends one FCM message per install. Tokens Firebase no longer knows are forgotten.
- Tapping a push opens the screen it is about (the `route` in the push's data; only paths inside the app). On the web,
  `app/web/firebase-messaging-sw.js` shows the push and opens that screen.

## Why not

- Sending from the database with pg_net straight to FCM: signing the Google token needs the private key in the
  database, and the text catalog belongs in code with tests.
- Retrying failed sends: a lost push is harmless, since the bell and the chat still show everything; retries would risk
  duplicates on the lock screen.
- Keeping sent pushes: the queue is only a work list. The notification and the message themselves are kept.
