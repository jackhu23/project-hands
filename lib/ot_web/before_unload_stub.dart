/// Without a browser there is no page to close; returns what stops guarding.
void Function() guardBrowserClose(bool Function() hasUnsavedChanges) => () {};
