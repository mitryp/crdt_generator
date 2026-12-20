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
  group('typed collection decoding codegen', () {
    test(
      'emits decodeList/decodeMap/decodeNullable calls for collection fields',
      () async {
        final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Model {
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

  Model({
    required this.id,
    required this.tags,
    required this.counts,
    required this.maybeTags,
    required this.matrix,
  });
}
''');

        final normalized = result.replaceAll(RegExp(r'\s+'), ' ');

        // List<String>
        expect(
          normalized,
          contains(
            "decodeLwwField<List<String>>( payload.fields[0], (v) => decodeList(v, decodeString), absent: () => [], context: 'Model.tags', )",
          ),
        );
        // Map<String, int>
        expect(
          normalized,
          contains(
            "decodeLwwField<Map<String, int>>( payload.fields[1], (v) => decodeMap(v, decodeInt), absent: () => {}, context: 'Model.counts', )",
          ),
        );
        // List<String>? (nullable)
        expect(
          normalized,
          contains(
            "decodeLwwField<List<String>?>( payload.fields[2], (v) => decodeNullable(v, (v) => decodeList(v, decodeString)), context: 'Model.maybeTags', )",
          ),
        );
        // List<List<int>> (nested)
        expect(
          normalized,
          contains(
            "decodeLwwField<List<List<int>>>( payload.fields[3], (v) => decodeList(v, (v) => decodeList(v, decodeInt)), absent: () => [], context: 'Model.matrix', )",
          ),
        );

        // No `!`: a missing index decodes as absent instead of crashing.
        expect(normalized, isNot(contains('payload.fields[0]!')));
      },
    );

    test('emits an explicit decoder for OrSet element types', () async {
      final result = await generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Model {
  @crdtId
  final String id;

  @orSet
  final Set<String> tags;

  Model({required this.id, required this.tags});
}
''');

      expect(
        result,
        contains('decodeOrSetField<String>(payload.fields[0], decodeString)'),
      );
    });

    test(
      'error: @lww field with an unsupported type is rejected at build time',
      () async {
        expect(
          () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

class Unsupported {}

@crdtModel
class Bad {
  @crdtId
  final String id;

  @lww
  final Unsupported value;

  Bad({required this.id, required this.value});
}
'''),
          throwsA(isA<Exception>()),
        );
      },
    );

    test(
      'error: @lww Map with non-String keys is rejected at build time',
      () async {
        expect(
          () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Bad {
  @crdtId
  final String id;

  @lww
  final Map<int, String> value;

  Bad({required this.id, required this.value});
}
'''),
          throwsA(isA<Exception>()),
        );
      },
    );

    test(
      'error: @orSet with an unsupported element type is rejected at build time',
      () async {
        expect(
          () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

class Unsupported {}

@crdtModel
class Bad {
  @crdtId
  final String id;

  @orSet
  final Set<Unsupported> value;

  Bad({required this.id, required this.value});
}
'''),
          throwsA(isA<Exception>()),
        );
      },
    );

    test(
      'error: @orSet with a List element type is rejected at build time',
      () async {
        expect(
          () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Bad {
  @crdtId
  final String id;

  @orSet
  final Set<List<int>> value;

  Bad({required this.id, required this.value});
}
'''),
          throwsA(isA<Exception>()),
        );
      },
    );

    test(
      'error: @orSet with a Map element type is rejected at build time',
      () async {
        expect(
          () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Bad {
  @crdtId
  final String id;

  @orSet
  final Set<Map<String, int>> value;

  Bad({required this.id, required this.value});
}
'''),
          throwsA(isA<Exception>()),
        );
      },
    );

    test('error: @orSet with a nested List<List<int>> element type is rejected '
        'at build time', () async {
      expect(
        () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Bad {
  @crdtId
  final String id;

  @orSet
  final Set<List<List<int>>> value;

  Bad({required this.id, required this.value});
}
'''),
        throwsA(isA<Exception>()),
      );
    });

    test(
      'error: @orSet with a nullable List element type is rejected at build time',
      () async {
        expect(
          () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

@crdtModel
class Bad {
  @crdtId
  final String id;

  @orSet
  final Set<List<int>?> value;

  Bad({required this.id, required this.value});
}
'''),
          throwsA(isA<Exception>()),
        );
      },
    );

    test(
      'error: @CrdtId field with an unsupported type is rejected at build time',
      () async {
        expect(
          () => generate('''
import 'package:crdt_model/crdt_model.dart';
part 'input.crdt.dart';

class Unsupported {}

@crdtModel
class Bad {
  @crdtId
  final Unsupported id;

  @lww
  final String name;

  Bad({required this.id, required this.name});
}
'''),
          throwsA(isA<Exception>()),
        );
      },
    );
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
