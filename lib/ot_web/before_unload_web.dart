import 'dart:js_interop';

extension type _Event(JSObject _) implements JSObject {
  external void preventDefault();
  external set returnValue(String value);
}

@JS('addEventListener')
external void _add(String type, JSFunction listener);

@JS('removeEventListener')
external void _remove(String type, JSFunction listener);

/// Makes the browser ask before the tab closes or reloads while
/// [hasUnsavedChanges] is true; returns what stops guarding.
void Function() guardBrowserClose(bool Function() hasUnsavedChanges) {
  final listener = ((_Event e) {
    if (!hasUnsavedChanges()) return;
    e.preventDefault();
    e.returnValue = '';
  }).toJS;
  _add('beforeunload', listener);
  return () => _remove('beforeunload', listener);
}
