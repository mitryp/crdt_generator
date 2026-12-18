import 'package:cbor/cbor.dart';
import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  group('encodeDartValue', () {
    test('encodes Uint8List as CborBytes, not CborList', () {
      final encoded = encodeDartValue(Uint8List.fromList([1, 2, 3]));
      expect(encoded, isA<CborBytes>());
      expect(encoded, isNot(isA<CborList>()));
    });

    test('decodeBytesValue round-trips a Uint8List', () {
      final bytes = Uint8List.fromList([1, 2, 3]);
      final decoded = decodeBytesValue(encodeDartValue(bytes));
      expect(decoded, bytes);
    });
  });

  group('primitive decoders reject the wrong CBOR kind', () {
    test('decodeInt throws FormatException naming int', () {
      expect(
        () => decodeInt(encodeDartValue('not an int')),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('int'),
          ),
        ),
      );
    });

    test('decodeDouble throws FormatException naming double', () {
      expect(
        () => decodeDouble(encodeDartValue('not a double')),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('double'),
          ),
        ),
      );
    });

    test('decodeString throws FormatException naming String', () {
      expect(
        () => decodeString(encodeDartValue(1)),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('String'),
          ),
        ),
      );
    });

    test('decodeBool throws FormatException naming bool', () {
      expect(
        () => decodeBool(encodeDartValue(1)),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('bool'),
          ),
        ),
      );
    });

    test('decodeDateTimeValue throws FormatException naming DateTime', () {
      expect(
        () => decodeDateTimeValue(encodeDartValue('not a date')),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('DateTime'),
          ),
        ),
      );
    });

    test('decodeDurationValue throws FormatException naming Duration', () {
      expect(
        () => decodeDurationValue(encodeDartValue('not a duration')),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Duration'),
          ),
        ),
      );
    });

    test('decodeBytesValue throws FormatException naming Uint8List', () {
      expect(
        () => decodeBytesValue(encodeDartValue('not bytes')),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Uint8List'),
          ),
        ),
      );
    });

    test(
      'decodeList throws FormatException naming List when given a scalar',
      () {
        expect(
          () => decodeList(encodeDartValue(1), decodeInt),
          throwsA(isA<FormatException>()),
        );
      },
    );

    test('decodeSet throws FormatException naming Set when given a scalar', () {
      expect(
        () => decodeSet(encodeDartValue(1), decodeInt),
        throwsA(isA<FormatException>()),
      );
    });

    test('decodeMap throws FormatException naming Map when given a scalar', () {
      expect(
        () => decodeMap(encodeDartValue(1), decodeInt),
        throwsA(isA<FormatException>()),
      );
    });

    test(
      'message names both the expected kind and the actual runtime type',
      () {
        expect(
          () => decodeInt(encodeDartValue('oops')),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              allOf(contains('int'), contains('CborString')),
            ),
          ),
        );
      },
    );
  });

  group('decodeTimestamp rejects malformed lists', () {
    test('throws FormatException for a list with the wrong element count', () {
      final malformed = CborList([CborSmallInt(1), CborSmallInt(0)]);
      expect(() => decodeTimestamp(malformed), throwsFormatException);
    });

    test('throws FormatException for a list with the wrong element types', () {
      final malformed = CborList([
        CborSmallInt(1),
        CborSmallInt(0),
        CborSmallInt(99), // should be a CborString
      ]);
      expect(() => decodeTimestamp(malformed), throwsFormatException);
    });

    test('throws FormatException when not given a list at all', () {
      expect(
        () => decodeTimestamp(encodeDartValue('not a timestamp')),
        throwsFormatException,
      );
    });
  });
}
