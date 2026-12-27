importScripts("https://www.gstatic.com/firebasejs/10.12.0/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.12.0/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: "AIzaSyCGx3322dfLzBCD38dVkjrLtRujKNgKUE4",
  authDomain: "talkie-9fdb2.firebaseapp.com",
  projectId: "talkie-9fdb2",
  storageBucket: "talkie-9fdb2.firebasestorage.app",
  messagingSenderId: "1049487702809",
  appId: "1:1049487702809:web:876673c5923d267d26a388"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  // Payload dengan field notification sudah ditampilkan otomatis oleh FCM Web SDK.
  if (payload.notification) return;

  const data = payload.data || {};
  self.registration.showNotification(data.title || "Talkie", {
    body: data.body || "Ada aktivitas baru di Talkie",
    icon: "/icons/Icon-192.png"
  });
});
