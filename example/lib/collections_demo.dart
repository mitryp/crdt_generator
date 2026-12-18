import 'package:crdt_model/crdt_model.dart';

part 'collections_demo.crdt.dart';

/// Demonstrates `@lww` fields typed as collections, to exercise the
/// generator's per-field decode functions (see crdt_model_gen's
/// `type_decoder.dart`).
@crdtModel
class CollectionsDemo {
  @crdtId
  final String id;

  @lww
  final List<String> tags;

  @lww
  final Map<String, int> counts;

  @lww
  final List<String>? maybeTags;

  @lww
  final List<List<int>> matrix;

  @lww
  final DateTime? reminderAt;

  @lww
  final Duration? snooze;

  CollectionsDemo({
    required this.id,
    required this.tags,
    required this.counts,
    required this.maybeTags,
    required this.matrix,
    required this.reminderAt,
    required this.snooze,
  });
}
