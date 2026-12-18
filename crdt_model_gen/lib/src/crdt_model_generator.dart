import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:crdt_model/crdt_model.dart';
import 'package:dart_style/dart_style.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:source_gen/source_gen.dart';

import 'analysis/model_descriptor.dart';
import 'analysis/model_parser.dart';
import 'emitters/codec_emitter.dart';
import 'emitters/debug_emitter.dart';
import 'emitters/crdt_class_emitter.dart';
import 'emitters/equality_emitter.dart';
import 'emitters/merge_emitter.dart';
import 'emitters/mutator_emitter.dart';
import 'emitters/proxy_helpers_emitter.dart';

final _formatter = DartFormatter(languageVersion: Version(3, 7, 0));

class CrdtModelGenerator extends GeneratorForAnnotation<CrdtModel> {
  @override
  String generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    if (element is! ClassElement) {
      throw InvalidGenerationSourceError(
        '@CrdtModel can only be applied to classes.',
        element: element,
      );
    }

    final descriptor = parseModel(element);

    // Build wrapper class with merge + equality + codec injected
    var classCode = emitCrdtClass(descriptor);
    final lastBrace = classCode.lastIndexOf('}');
    classCode = classCode.substring(0, lastBrace);

    final result = StringBuffer(classCode);
    result.writeln(emitCodec(descriptor));
    result.writeln(emitMerge(descriptor));
    result.writeln(emitDebug(descriptor));
    result.writeln(emitEquality(descriptor));
    result.writeln('}');
    result.writeln();

    // Mutator proxy, create factory, and context extension
    result.writeln(emitMutator(descriptor));
    result.writeln();

    // Proxy helpers for PnCounter and OrSet operators, each emitted only
    // when the model actually has a field of that kind (otherwise the
    // unused class trips `unused_element` under `--fatal-infos`).
    final hasPnCounter = descriptor.fields.any(
      (f) => f.kind == CrdtFieldKind.pnCounter,
    );
    final hasOrSet = descriptor.fields.any(
      (f) => f.kind == CrdtFieldKind.orSet,
    );
    if (hasPnCounter) {
      result.writeln(emitPnCounterProxy());
    }
    if (hasOrSet) {
      result.writeln(emitOrSetProxy());
    }

    try {
      return _formatter.format(result.toString());
    } catch (_) {
      return result.toString();
    }
  }
}
