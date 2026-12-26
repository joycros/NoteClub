import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';

import 'parcalar/ac_kapa_parcasi.dart';

/// Ekran klavyesinden gelen, editörün kendi başına doğru yapamadığı işler.
/// Editör, araya girilen işten sonra klavyeye eski yazıyı geri bildirir;
/// klavye yeni satırı bilsin diye ardından [_tazele] çağrılır.
abstract class _KlavyeOlayi extends AppFlowyKeyboardServiceInterceptor {
  void _tazele(EditorState e) => Timer.run(() {
    final s = e.isDisposed ? null : e.selection;
    final k = e.isDisposed ? null : e.service.keyboardService;
    // Öneriyi unutturmanın başka yolu yok.
    // ignore: invalid_use_of_visible_for_testing_member
    if (s == null || k is! KeyboardServiceWidgetState) return;
    // Öneri satırında bekleyen sözcük eski satırındı.
    k.textInputService.clearComposingTextRange();
    k.enableKeyBoard(s);
  });
}

/// Ekran klavyesinin silme tuşu editöre kısayollardan geçmeden gelir.
class AcKapaSilme extends _KlavyeOlayi {
  @override
  Future<bool> interceptDelete(
    TextEditingDeltaDeletion deletion,
    EditorState editorState,
  ) async {
    if (!kapaliAcKapayaBirlestir(editorState)) return false;
    _tazele(editorState);
    return true;
  }
}

/// Bazı klavyeler Enter'ı, önerisi süren sözcükle birlikte ya da düzelttiği
/// sözcüğün sonunda gönderir (tablete bağlı klavyede hep böyle). Editör bunu
/// Enter saymaz, satırın içine görünmez bir satır sonu koyardı.
class SatirSonu extends _KlavyeOlayi {
  /// Yalnız sonunda tek satır sonu varsa ondan öncesi, yoksa null.
  static String? _oncesi(String yazi) {
    final son = yazi.length - 1;
    return son >= 0 && yazi.indexOf('\n') == son
        ? yazi.substring(0, son)
        : null;
  }

  @override
  Future<bool> interceptInsert(
    TextEditingDeltaInsertion insertion,
    EditorState editorState,
    List<CharacterShortcutEvent> characterShortcutEvents,
  ) async {
    final once = _oncesi(insertion.textInserted);
    if (once == null || once.isEmpty && insertion.composing.isCollapsed) {
      return false;
    }
    final e = editorState, s = e.selection;
    if (s == null || !s.isCollapsed) return false;
    final n = e.getNodeAtPath(s.end.path);
    if (n?.delta == null) return false;
    if (once.isNotEmpty) {
      await e.apply(
        e.transaction
          ..insertText(
            n!,
            s.startIndex,
            once,
            toggledAttributes: e.toggledStyle,
            sliceAttributes: e.sliceUpcomingAttributes,
          )
          ..afterSelection = Selection.collapsed(
            Position(path: n.path, offset: s.startIndex + once.length),
          ),
      );
    }
    return _enter(e, characterShortcutEvents);
  }

  @override
  Future<bool> interceptReplace(
    TextEditingDeltaReplacement replacement,
    EditorState editorState,
    List<CharacterShortcutEvent> characterShortcutEvents,
  ) async {
    final once = _oncesi(replacement.replacementText);
    final yer = replacement.replacedRange;
    final e = editorState, s = e.selection;
    if (once == null || s == null || !s.isSingle || yer.start < 0) return false;
    final n = e.getNodeAtPath(s.end.path);
    final boy = n?.delta?.length;
    if (boy == null || yer.end > boy) return false;
    await e.apply(
      e.transaction
        ..replaceText(n!, yer.start, yer.end - yer.start, once)
        ..afterSelection = Selection.collapsed(
          Position(path: n.path, offset: yer.start + once.length),
        ),
    );
    return _enter(e, characterShortcutEvents);
  }

  Future<bool> _enter(EditorState e, List<CharacterShortcutEvent> l) async {
    for (final k in l) {
      if (k.character == '\n' && await k.handler(e)) break;
    }
    _tazele(e);
    return true;
  }
}
