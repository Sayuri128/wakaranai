import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum ReaderPageKey { next, previous, left, right }

ReaderPageKey? readerPageKeyFor(LogicalKeyboardKey key) {
  if (key == LogicalKeyboardKey.pageDown ||
      key == LogicalKeyboardKey.arrowDown) {
    return ReaderPageKey.next;
  }
  if (key == LogicalKeyboardKey.pageUp || key == LogicalKeyboardKey.arrowUp) {
    return ReaderPageKey.previous;
  }
  if (key == LogicalKeyboardKey.arrowRight) {
    return ReaderPageKey.right;
  }
  if (key == LogicalKeyboardKey.arrowLeft) {
    return ReaderPageKey.left;
  }
  return null;
}

class ReaderPageKeys {
  ReaderPageKeys({required this.onKey, required this.isActive});

  final void Function(ReaderPageKey key) onKey;
  final bool Function() isActive;

  bool _attached = false;

  void attach() {
    if (_attached) {
      return;
    }
    _attached = true;
    HardwareKeyboard.instance.addHandler(_handle);
  }

  void detach() {
    if (!_attached) {
      return;
    }
    _attached = false;
    HardwareKeyboard.instance.removeHandler(_handle);
  }

  bool _handle(KeyEvent event) {
    final ReaderPageKey? pageKey = readerPageKeyFor(event.logicalKey);
    if (pageKey == null || !isActive() || _isTyping()) {
      return false;
    }
    if (event is! KeyUpEvent) {
      onKey(pageKey);
    }
    return true;
  }

  bool _isTyping() {
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null) {
      return false;
    }
    return focused.widget is EditableText ||
        focused.findAncestorWidgetOfExactType<EditableText>() != null;
  }
}
