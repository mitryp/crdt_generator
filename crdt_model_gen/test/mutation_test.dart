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
  group('Mutation code generation', () {
    test('generates mutator class', () async {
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

      expect(result, contains(r'class _$CrdtItemMutator'));
      expect(result, contains('set name(String value)'));
    });

    test('generates create factory', () async {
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

      expect(result, contains(r'static $CrdtItem create'));
      expect(result, contains('CrdtContext ctx'));
      expect(result, contains('required String id'));
      expect(result, contains('required String name'));
    });

    test('generates context extension with mutate and softDelete', () async {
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

      expect(result, contains(r'extension $CrdtItemMutation on CrdtContext'));
      expect(result, contains(r'$CrdtItem mutateItem($CrdtItem record'));
      expect(result, contains(r'$CrdtItem softDeleteItem($CrdtItem record'));
      expect(result, contains('LwwField(true, ts)'));
    });

    test('generates PnCounter proxy in mutator', () async {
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

      expect(result, contains('_PnCounterProxy get count'));
      expect(result, contains('class _PnCounterProxy'));
      expect(result, contains('void increment'));
      expect(result, contains('void decrement'));
    });

    test('generates OrSet proxy in mutator', () async {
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

      expect(result, contains('_OrSetProxy<String> get tags'));
      expect(result, contains('class _OrSetProxy<T>'));
      expect(result, contains('void add(T element)'));
      expect(result, contains('void remove(T element)'));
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
