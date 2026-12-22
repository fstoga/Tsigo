import 'package:web/web.dart' as web;

const String _key = 'tsigo_active_tab_session';

/// Web implementation backed by `window.sessionStorage`: survives OAuth
/// redirects and reloads within the same tab, and clears automatically when
/// the browser tab is closed.
bool hasActiveSession() => web.window.sessionStorage.getItem(_key) == '1';

void markActiveSession() => web.window.sessionStorage.setItem(_key, '1');

void clearActiveSession() => web.window.sessionStorage.removeItem(_key);
