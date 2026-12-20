import 'package:crdt_model/crdt_model.dart';

part 'position_like.crdt.dart';

/// Fields added after the first release come after the original ones, so
/// the original fields keep their indices and older payloads stay readable.
@crdtModel
class PositionLike {
  @crdtId
  final String id;

  @lww
  final String name;

  @pnCounter
  final int assignments;

  @orSet
  final Set<String> tags;

  @lww
  final String? icon;

  @lww
  final String colour;

  @lww
  final List<String> notes;

  PositionLike({
    required this.id,
    required this.name,
    required this.assignments,
    required this.tags,
    this.icon,
    this.colour = 'grey',
    required this.notes,
  });
}
