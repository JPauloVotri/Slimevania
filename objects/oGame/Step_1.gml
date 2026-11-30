if (startRoomRevealRemaining > 0) {
    startRoomRevealRemaining = max(0, startRoomRevealRemaining - delta_time / 1000000);
    if (startRoomRevealRemaining > 0) exit;
}

inputManager.run();
