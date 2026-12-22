'use strict';

const DARTS_DEVICE_KEY = 'balenzo-dartboard-v7';
const DARTS_EXIT_KEY = 'balenzo-dartboard-exit-v7';

if (localStorage.getItem(DARTS_DEVICE_KEY)) {
  const expiry = Number(sessionStorage.getItem(DARTS_EXIT_KEY)) || 0;
  const returnToBoard = () => {
    if (Date.now() >= expiry) location.replace('./tablet.html');
  };
  returnToBoard();
  if (expiry > Date.now()) {
    setTimeout(returnToBoard, expiry - Date.now());
    window.addEventListener('pageshow',returnToBoard);
    document.addEventListener('visibilitychange',returnToBoard);
  }
}
