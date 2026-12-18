import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:crdt_model_gen/builder.dart';
import 'package:test/test.dart';

const _annotations = '''
class CrdtModel { const CrdtModel(); }
const crdtModel = CrdtModel();
class CrdtId { const CrdtId(); }
const crdtId = CrdtId();
class Lww { final int? index; const Lww({this.index}); }
const lww = Lww();
class PnCounter { final int? index; const PnCounter({this.index}); }
const pnCounter = PnCounter();
class OrSet { final int? index; const OrSet({this.index}); }
const orSet = OrSet();
class CrdtIgnore { const CrdtIgnore(); }
const crdtIgnore = CrdtIgnore();
''';

void main() {
  group('CrdtModelGenerator', () {
    test('generates wrapper class with LWW fields', () async {
      final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Transaction {
  @crdtId
  final String id;

  @lww
  final double amount;

  @lww
  final String category;

  Transaction({
    required this.id,
    required this.amount,
    required this.category,
  });
}
''');

      expect(result, contains(r'class $CrdtTransaction implements CrdtRecord'));
      expect(result, contains('double get amount'));
      expect(result, contains('String get category'));
      expect(result, contains('bool get isDeleted'));
      expect(result, contains('merge'));
      expect(result, contains('operator =='));
      expect(result, contains('int get hashCode'));
      expect(result, contains('String toString()'));
    });

    test('generates PnCounter field', () async {
      final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Counter {
  @crdtId
  final String id;

  @pnCounter
  final int count;

  Counter({required this.id, required this.count});
}
''');

      expect(result, contains('PnCounterField'));
      expect(result, contains('int get count'));
    });

    test('generates OrSet field', () async {
      final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class TaggedItem {
  @crdtId
  final String id;

  @orSet
  final Set<String> tags;

  TaggedItem({required this.id, required this.tags});
}
''');

      expect(result, contains('OrSetField<String>'));
      expect(result, contains('Set<String> get tags'));
    });

    test('generates merge method', () async {
      final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Item {
  @crdtId
  final String id;

  @lww
  final String name;

  Item({required this.id, required this.name});
}
''');

      expect(result, contains(r'$CrdtItem merge($CrdtItem other)'));
      expect(result, contains('_name.merge(other._name)'));
      expect(result, contains('_deleted.merge(other._deleted)'));
    });

    test('error: missing @CrdtId', () async {
      expect(
        () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class NoId {
  @lww
  final String name;

  NoId({required this.name});
}
'''),
        throwsA(isA<Exception>()),
      );
    });

    test('error: multiple @CrdtId', () async {
      expect(
        () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class TwoIds {
  @crdtId
  final String id1;

  @crdtId
  final String id2;

  @lww
  final String name;

  TwoIds({required this.id1, required this.id2, required this.name});
}
'''),
        throwsA(isA<Exception>()),
      );
    });

    test('error: @PnCounter on non-int', () async {
      expect(
        () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Bad {
  @crdtId
  final String id;

  @pnCounter
  final double count;

  Bad({required this.id, required this.count});
}
'''),
        throwsA(isA<Exception>()),
      );
    });

    test('error: @OrSet on non-Set', () async {
      expect(
        () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Bad {
  @crdtId
  final String id;

  @orSet
  final List<String> items;

  Bad({required this.id, required this.items});
}
'''),
        throwsA(isA<Exception>()),
      );
    });

    test('error: nullable @CrdtId', () async {
      expect(
        () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Bad {
  @crdtId
  final String? id;

  @lww
  final String name;

  Bad({this.id, required this.name});
}
'''),
        throwsA(isA<Exception>()),
      );
    });

    test(
      'model with only LWW fields emits no PnCounter/OrSet proxy helpers',
      () async {
        final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Item {
  @crdtId
  final String id;

  @lww
  final String name;

  Item({required this.id, required this.name});
}
''');

        expect(result, isNot(contains('_PnCounterProxy')));
        expect(result, isNot(contains('_OrSetProxy')));
      },
    );

    test(
      'model with only a PnCounter field does not emit _OrSetProxy',
      () async {
        final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Counter {
  @crdtId
  final String id;

  @pnCounter
  final int count;

  Counter({required this.id, required this.count});
}
''');

        expect(result, contains('class _PnCounterProxy'));
        expect(result, isNot(contains('_OrSetProxy')));
      },
    );

    test(
      'model with only an OrSet field does not emit _PnCounterProxy',
      () async {
        final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class TaggedItem {
  @crdtId
  final String id;

  @orSet
  final Set<String> tags;

  TaggedItem({required this.id, required this.tags});
}
''');

        expect(result, contains('class _OrSetProxy'));
        expect(result, isNot(contains('_PnCounterProxy')));
      },
    );

    test(
      'lastUpdatedAt considers PnCounter and OrSet fields',
      () async {
        final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Item {
  @crdtId
  final String id;

  @lww
  final String name;

  @pnCounter
  final int count;

  @orSet
  final Set<String> tags;

  Item({
    required this.id,
    required this.name,
    required this.count,
    required this.tags,
  });
}
''');

        expect(result, contains('_count.updatedAt'));
        expect(result, contains('_tags.lastChangedAt'));
      },
    );

    test('error: abstract class', () async {
      expect(
        () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
abstract class Bad {
  @crdtId
  String get id;

  @lww
  String get name;
}
'''),
        throwsA(isA<Exception>()),
      );
    });
  });
}

Future<String> generate(String source) async {
  final srcs = <String, String>{
    'crdt_model|lib/crdt_model.dart':
        "export 'src/annotations/annotations.dart';",
    'crdt_model|lib/src/annotations/annotations.dart': _annotations,
    'a|lib/input.dart': source,
  };

  final result = await testBuilder(
    crdtModelBuilder(BuilderOptions.empty),
    srcs,
    rootPackage: 'a',
    flattenOutput: true,
  );

  if (!result.succeeded) {
    throw Exception(result.errors.join('\n'));
  }

  final generatedAssets = result.outputs.where(
    (id) => id.path.endsWith('.crdt.dart'),
  );

  final buffer = StringBuffer();
  for (final asset in generatedAssets) {
    final content = await result.readerWriter.readAsString(asset);
    buffer.writeln(content);
  }

  return buffer.toString();
}
