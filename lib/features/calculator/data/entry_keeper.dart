import 'package:flutter/services.dart';

import '../domain/entry.dart';

/// Confie la saisie à Android, qui la rend s'il a dû fermer l'app en
/// arrière-plan.
///
/// Un `RestorationMixin` retiendrait la première image jusqu'à sa réponse.
final class EntryKeeper {
  static const _key = 'calculator.entry';

  RestorationBucket? _bucket;

  Future<Entry> load() async {
    _bucket = await ServicesBinding.instance.restorationManager.rootBucket;
    final data = _bucket?.read<List<Object?>>(_key);
    return data == null ? const Entry.empty() : Entry.decode(data);
  }

  void save(Entry entry) => _bucket?.write(_key, entry.encode());
}
