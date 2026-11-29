if (other.isDying || oGame.isPaused) exit;

other.hits += other.actorManager.getHealth();
other.begin_death();
