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

// Regression coverage for the bug where `fromCbor` read every field as
// `payload.fields[idx]!`: a payload written before a field existed has no
// entry at its index, so the `!` crashed decoding with a null-check error
// instead of treating the field as absent.
void main() {
  group('fromCbor codegen tolerates a payload missing a field', () {
    test(
      'no field read uses a null-check operator on payload.fields',
      () async {
        final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class PositionRecord {
  @crdtId
  final String id;

  @lww
  final String label;

  @lww
  final String? icon;

  @pnCounter
  final int uses;

  @orSet
  final Set<String> aliases;

  PositionRecord({
    required this.id,
    required this.label,
    required this.icon,
    required this.uses,
    required this.aliases,
  });
}
''');

        // The old, crash-prone shape: `payload.fields[N]!`.
        expect(result, isNot(contains(RegExp(r'payload\.fields\[-?\d+\]!'))));
      },
    );

    test('non-nullable LWW field is decoded with a context naming the class '
        'and field', () async {
      final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class PositionRecord {
  @crdtId
  final String id;

  @lww
  final String label;

  PositionRecord({required this.id, required this.label});
}
''');

      expect(
        result.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          "decodeLwwField<String>( payload.fields[0], decodeString, context: 'PositionRecord.label',",
        ),
      );
    });

    test('deleted field is decoded with a context too', () async {
      final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class PositionRecord {
  @crdtId
  final String id;

  @lww
  final String label;

  PositionRecord({required this.id, required this.label});
}
''');

      expect(
        result.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          "decodeLwwField<bool>( payload.fields[-1], decodeBool, absent: () => false, context: 'PositionRecord.deleted',",
        ),
      );
    });
  });

  group('absent fallback passed to decodeLwwField', () {
    Future<String> decodeCall(String fields, String ctorParams) async {
      final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Model {
  @crdtId
  final String id;

  $fields

  Model({required this.id, $ctorParams});
}
''');
      return result.replaceAll(RegExp(r'\s+'), ' ');
    }

    test('nullable field has no fallback, so decodes to null', () async {
      final result = await decodeCall(
        '@lww final String? icon;',
        'required this.icon',
      );
      expect(
        result,
        contains(
          "decodeLwwField<String?>( payload.fields[0], (v) => decodeNullable(v, decodeString), context: 'Model.icon',",
        ),
      );
    });

    test('constructor default becomes the fallback', () async {
      final result = await decodeCall(
        '@lww final String label;',
        "this.label = 'untitled'",
      );
      expect(
        result,
        contains(
          "decodeLwwField<String>( payload.fields[0], decodeString, absent: () => 'untitled', context: 'Model.label',",
        ),
      );
    });

    test('non-nullable List without default falls back to []', () async {
      final result = await decodeCall(
        '@lww final List<String> tags;',
        'required this.tags',
      );
      expect(result, contains('absent: () => [], context: \'Model.tags\','));
    });

    test('non-nullable Set and Map without default fall back to {}', () async {
      final result = await decodeCall(
        '@lww final Set<String> aliases; @lww final Map<String, int> counts;',
        'required this.aliases, required this.counts',
      );
      expect(result, contains('absent: () => {}, context: \'Model.aliases\','));
      expect(result, contains('absent: () => {}, context: \'Model.counts\','));
    });

    test('non-nullable scalar without default has no fallback', () async {
      final result = await decodeCall(
        '@lww final int count;',
        'required this.count',
      );
      expect(
        result,
        contains(
          "decodeLwwField<int>( payload.fields[0], decodeInt, context: 'Model.count',",
        ),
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
