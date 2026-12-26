import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
// ignore: implementation_imports
import 'package:appflowy_editor/src/history/undo_manager.dart';
import 'package:flutter/widgets.dart';

import '../dil/dil.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/tablo_parcasi.dart';

/// Editörün kendi "yinele"si iki yerde yanılır: bir adım yineleyince
/// sıradakileri siler; her şey geri alındıktan sonra yeni bir şey yazılınca da
/// eski adımları silmez, onlar yeni yazının üstüne biner ve notu bozar.
extension GeriAlma on EditorState {
  /// Yeni bir değişiklik yapılınca yinelenecek eski adım kalmaz.
  StreamSubscription<EditorTransactionValue> yinelemeyiKoru() =>
      transactionStream.listen((d) {
        final (zaman, _, secenek) = d;
        if (zaman == TransactionTime.before && secenek.recordUndo) {
          undoManager.redoStack.clear();
        }
      });

  void yinele() {
    final h = undoManager.redoStack.pop();
    if (h == null) return;
    final t = h.toTransaction(this);
    apply(t, options: const ApplyOptions(recordUndo: false));
    undoManager.undoStack.push(
      HistoryItem()
        ..addAll(t.operations)
        ..beforeSelection = t.beforeSelection
        ..afterSelection = t.afterSelection
        ..seal(),
    );
  }
}

/// Bağlı klavyede Ctrl+Y ve Ctrl+Shift+Z ile yineleme; tabloda Enter, ekran
/// klavyesindeki gibi sıradaki hücreye geçer.
final notKisayollari = [
  for (final k in standardCommandShortcutEvents)
    if (k == redoCommand)
      CommandShortcutEvent(
        key: k.key,
        getDescription: () => 'Yinele'.tr,
        command: 'ctrl+y,ctrl+shift+z',
        handler: (e) {
          e.yinele();
          return KeyEventResult.handled;
        },
      )
    else if (k == backspaceCommand)
      CommandShortcutEvent(
        key: k.key,
        getDescription: () => k.description ?? '',
        command: k.command,
        handler: (e) =>
            kapaliAcKapayaBirlestir(e) ? KeyEventResult.handled : k.handler(e),
      )
    else if (k == enterInTableCell)
      CommandShortcutEvent(
        key: k.key,
        getDescription: () => 'Sıradaki hücre'.tr,
        command: 'enter',
        handler: (e) {
          if (e.secilenHucre == null) return KeyEventResult.ignored;
          e.sonrakiHucre();
          return KeyEventResult.handled;
        },
      )
    else
      k,
];
