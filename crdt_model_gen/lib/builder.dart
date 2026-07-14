import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'src/crdt_model_generator.dart';

/// Builder factory for `build_runner`.
Builder crdtModelBuilder(BuilderOptions options) =>
    PartBuilder(
      [CrdtModelGenerator()],
      '.crdt.dart',
      header: '// ignore_for_file: library_private_types_in_public_api',
    );
