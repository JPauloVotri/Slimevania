if (surface_exists(viewSurface)) {
    surface_free(viewSurface);
    viewSurface = -1;
}
if (surface_exists(deathSurface)) surface_free(deathSurface);
if (surface_exists(powerupSurface)) surface_free(powerupSurface);
