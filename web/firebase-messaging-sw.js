importScripts('https://www.gstatic.com/firebasejs/11.0.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/11.0.2/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyARdcciYhgSFSV5iUsdj9XGDdzGhPxaX1Y',
  authDomain: 'hanproject-18.firebaseapp.com',
  projectId: 'hanproject-18',
  storageBucket: 'hanproject-18.firebasestorage.app',
  messagingSenderId: '697334511638',
  appId: '1:697334511638:web:eb33ad7cb76ada64479d37',
  measurementId: 'G-WPC007RE03',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const title = (payload.notification && payload.notification.title) || 'Notifikasi';
  const options = {
    body: (payload.notification && payload.notification.body) || '',
    icon: '/icons/Icon-192.png',
    data: payload.data || {},
  };
  self.registration.showNotification(title, options);
});
