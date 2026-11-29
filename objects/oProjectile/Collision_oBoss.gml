if (hasImpacted || object_index != oProjectile) exit;
if (other.projectileGuardActive || other.receive_damage(4, BOSS_ATTACK.SHOT)) on_collision(other);
