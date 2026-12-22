/// Non-web implementation: starts `false` on every fresh app launch so
/// sessions created without "Keep me signed in" are signed out upon restart.
bool _active = false;

bool hasActiveSession() => _active;

void markActiveSession() => _active = true;

void clearActiveSession() => _active = false;
