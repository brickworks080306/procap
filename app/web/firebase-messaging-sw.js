// Shows ProCap's push notifications in the browser while the web app is closed (ADR 0014). The app passes its Firebase
// settings in this file's address when it registers it. Tapping a notification opens the screen it is about.
importScripts('https://www.gstatic.com/firebasejs/13.4.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/13.4.0/firebase-messaging-compat.js');

const settings = new URL(self.location.href).searchParams;
firebase.initializeApp({
  apiKey: settings.get('apiKey'),
  projectId: settings.get('projectId'),
  messagingSenderId: settings.get('messagingSenderId'),
  appId: settings.get('appId'),
});
firebase.messaging();
