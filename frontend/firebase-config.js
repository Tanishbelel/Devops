// Firebase Configuration - Using Compat SDK
// Loaded via script tags in index.html

const firebaseConfig = {
  apiKey: "AIzaSyCgLWwdm5O_CJPycwB9N4yzRx3cT-065oE",
  authDomain: "devops-700ac.firebaseapp.com",
  databaseURL: "https://devops-700ac-default-rtdb.firebaseio.com",
  projectId: "devops-700ac",
  storageBucket: "devops-700ac.firebasestorage.app",
  messagingSenderId: "796926165707",
  appId: "1:796926165707:web:1fd7305971be5ba730d14e",
  measurementId: "G-J77WDQX3XD"
};

// Initialize Firebase with compat SDK
if (typeof firebase !== 'undefined') {
  firebase.initializeApp(firebaseConfig);
  console.log("✅ Firebase initialized successfully");
} else {
  console.error("❌ Firebase SDK not loaded. Check script tags in index.html");
}
