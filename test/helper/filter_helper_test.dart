import 'dart:convert';

import 'package:fabric_flutter/component/input_data.dart';
import 'package:fabric_flutter/helper/filter_helper.dart';
import 'package:fabric_flutter/serialized/filter_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds the canonical filter set backing the cross-repo golden vector.
///
/// Every entry carries both a non-null operator and a non-null value, so the
/// encoded bytes are stable across the inclusion-rule change and can be handed
/// to the TypeScript decoder as a conformance fixture.
List<FilterData> canonicalFilters() => [
  FilterData(
    id: 'status',
    type: InputDataType.string,
    operator: FilterOperator.equal,
    value: 'active',
    index: 0,
  ),
  FilterData(
    id: 'amount',
    type: InputDataType.int,
    operator: FilterOperator.greaterThan,
    value: 100,
    index: 1,
  ),
  FilterData(
    id: 'created',
    type: InputDataType.date,
    operator: FilterOperator.between,
    value: [DateTime.utc(2024, 1, 1), DateTime.utc(2024, 3, 31)],
    index: 2,
  ),
  FilterData(
    id: 'sort',
    type: InputDataType.string,
    operator: FilterOperator.sort,
    value: ['created', 'desc'],
    index: 3,
  ),
];

/// Golden payload produced by [FilterHelper.encode] for [canonicalFilters].
///
/// Measured from a live encode rather than transcribed from the source, so it
/// is evidence of the wire format instead of a restatement of the intent.
const String canonicalEncoded =
    'W3siaWQiOiJzdGF0dXMiLCJ0eXBlIjoic3RyaW5nIiwib3BlcmF0b3IiOiJlcXVhbCIsInZh'
    'bHVlIjoiYWN0aXZlIiwiaW5kZXgiOjB9LHsiaWQiOiJhbW91bnQiLCJ0eXBlIjoiaW50Iiwi'
    'b3BlcmF0b3IiOiJncmVhdGVyVGhhbiIsInZhbHVlIjoxMDAsImluZGV4IjoxfSx7ImlkIjoi'
    'Y3JlYXRlZCIsInR5cGUiOiJkYXRlIiwib3BlcmF0b3IiOiJiZXR3ZWVuIiwidmFsdWUiOlsi'
    'MjAyNC0wMS0wMVQwMDowMDowMC4wMDBaIiwiMjAyNC0wMy0zMVQwMDowMDowMC4wMDBaIl0s'
    'ImluZGV4IjoyfSx7ImlkIjoic29ydCIsInR5cGUiOiJzdHJpbmciLCJvcGVyYXRvciI6InNv'
    'cnQiLCJ2YWx1ZSI6WyJjcmVhdGVkIiwiZGVzYyJdLCJpbmRleCI6M31d';

/// Golden payload for `FilterHelper.encode(canonicalFilters(), includeSort: false)`.
///
/// Measured from a live encode, like [canonicalEncoded]. This is the fixture a
/// service that receives ordering through its own parameter should validate
/// against: it is [canonicalEncoded] minus the sort row, with the surviving
/// rows keeping their original indices.
const String canonicalEncodedNoSort =
    'W3siaWQiOiJzdGF0dXMiLCJ0eXBlIjoic3RyaW5nIiwib3BlcmF0b3IiOiJlcXVhbCIsInZh'
    'bHVlIjoiYWN0aXZlIiwiaW5kZXgiOjB9LHsiaWQiOiJhbW91bnQiLCJ0eXBlIjoiaW50Iiwi'
    'b3BlcmF0b3IiOiJncmVhdGVyVGhhbiIsInZhbHVlIjoxMDAsImluZGV4IjoxfSx7ImlkIjoi'
    'Y3JlYXRlZCIsInR5cGUiOiJkYXRlIiwib3BlcmF0b3IiOiJiZXR3ZWVuIiwidmFsdWUiOlsi'
    'MjAyNC0wMS0wMVQwMDowMDowMC4wMDBaIiwiMjAyNC0wMy0zMVQwMDowMDowMC4wMDBaIl0s'
    'ImluZGV4IjoyfV0=';

void main() {
  group('FilterHelper.encode', () {
    test('should produce the byte-exact golden payload', () {
      // Arrange
      final filters = canonicalFilters();

      // Act
      final encoded = FilterHelper.encode(filters);

      // Assert — pins the cross-repo wire format. A change here is a breaking
      // change for every decoder, not a refactor.
      expect(encoded, canonicalEncoded);
    });

    test('should include sort directives by default', () {
      // Arrange — the default must not change, or every existing caller's
      // deep-link round-trip silently loses its ordering.
      final filters = canonicalFilters();

      // Act
      final decoded = FilterHelper.decode(FilterHelper.encode(filters));

      // Assert
      expect(
        decoded.any((e) => e.operator == FilterOperator.sort),
        isTrue,
        reason: 'default encode must keep sort so the UI can restore it',
      );
    });

    test('should produce the byte-exact sort-free golden payload', () {
      // Arrange
      final filters = canonicalFilters();

      // Act
      final encoded = FilterHelper.encode(filters, includeSort: false);

      // Assert — the second cross-repo fixture. Pinned for the same reason as
      // the default vector: a change here breaks a decoder, not a refactor.
      expect(encoded, canonicalEncodedNoSort);
    });

    test('should drop sort rows when includeSort is false', () {
      // Arrange
      final filters = canonicalFilters();

      // Act
      final decoded = FilterHelper.decode(
        FilterHelper.encode(filters, includeSort: false),
      );

      // Assert
      expect(decoded.any((e) => e.operator == FilterOperator.sort), isFalse);
    });

    test('should keep the non-sort rows intact when includeSort is false', () {
      // Arrange — positive control for the drop test above. Without it that
      // assertion would also pass on an encoder that dropped everything.
      final filters = canonicalFilters();

      // Act
      final decoded = FilterHelper.decode(
        FilterHelper.encode(filters, includeSort: false),
      );

      // Assert
      expect(decoded.map((e) => e.id).toList(), [
        'status',
        'amount',
        'created',
      ]);
    });

    test('should preserve original indices when a sort row is dropped', () {
      // Arrange — a sort row in the middle, so renumbering would be visible.
      final filters = [
        FilterData(
          id: 'status',
          type: InputDataType.string,
          operator: FilterOperator.equal,
          value: 'active',
          index: 0,
        ),
        FilterData(
          id: 'sort',
          type: InputDataType.string,
          operator: FilterOperator.sort,
          value: ['created', 'desc'],
          index: 1,
        ),
        FilterData(
          id: 'amount',
          type: InputDataType.int,
          operator: FilterOperator.greaterThan,
          value: 100,
          index: 2,
        ),
      ];

      // Act
      final decoded = FilterHelper.decode(
        FilterHelper.encode(filters, includeSort: false),
      );

      // Assert — indices come from the model, not the list position, so the
      // surviving rows keep 0 and 2 rather than being renumbered to 0 and 1.
      expect(decoded.map((e) => e.index).toList(), [0, 2]);
    });

    test('should keep a real constraint on a field named sort', () {
      // Arrange — capability guard. The exclusion tests the operator alone, so
      // a legitimate filter on a field called `sort` must survive.
      final filters = [
        FilterData(
          id: 'sort',
          type: InputDataType.string,
          operator: FilterOperator.equal,
          value: 'manual',
          index: 0,
        ),
      ];

      // Act
      final decoded = FilterHelper.decode(
        FilterHelper.encode(filters, includeSort: false),
      );

      // Assert
      expect(decoded.length, 1);
      expect(decoded.first.operator, FilterOperator.equal);
    });

    test('should return null when only sort remains and includeSort is '
        'false', () {
      // Arrange
      final filters = [
        FilterData(
          id: 'sort',
          type: InputDataType.string,
          operator: FilterOperator.sort,
          value: ['created', 'desc'],
          index: 0,
        ),
      ];

      // Act
      final encoded = FilterHelper.encode(filters, includeSort: false);

      // Assert — an empty payload must stay omittable rather than encode `[]`.
      expect(encoded, isNull);
    });

    test('should emit exactly the five serialized keys and nothing else', () {
      // Arrange — the security claim is structural: the payload has no slot a
      // table name or SQL fragment could occupy.
      final filters = canonicalFilters();

      // Act
      final encoded = FilterHelper.encode(filters)!;
      final decoded =
          json.decode(utf8.fuse(base64).decode(encoded)) as List<dynamic>;

      // Assert
      for (final entry in decoded) {
        expect((entry as Map<String, dynamic>).keys.toSet(), {
          'id',
          'type',
          'operator',
          'value',
          'index',
        });
      }
    });

    test('should carry no SQL keyword or backtick-quoted identifier', () {
      // Arrange
      final filters = canonicalFilters();

      // Act
      final plain = utf8.fuse(base64).decode(FilterHelper.encode(filters)!);

      // Assert — a denylist is the wrong control for input, but it is a valid
      // assertion about output we fully generate.
      expect(plain, isNot(contains('`')));
      for (final token in ['select ', ' from ', ' where ', '--', ';']) {
        expect(plain.toLowerCase(), isNot(contains(token)));
      }
    });

    test('should return null for an empty filter list', () {
      // Arrange, Act & Assert
      expect(FilterHelper.encode([]), isNull);
    });

    test('should return null when no filter carries an operator', () {
      // Arrange — every entry is an inactive shell.
      final filters = [
        FilterData(id: 'a', operator: null, value: 'x'),
        FilterData(id: 'b', operator: null, value: 'y'),
      ];

      // Act & Assert
      expect(FilterHelper.encode(filters), isNull);
    });

    test('should drop entries that have no operator', () {
      // Arrange — positive control for the two null-returning tests above:
      // proves the list is reachable and that exclusion is per-entry, not a
      // blanket failure.
      final filters = [
        FilterData(id: 'kept', operator: FilterOperator.equal, value: 'yes'),
        FilterData(id: 'noOperator', operator: null, value: 'orphan'),
      ];

      // Act
      final plain = utf8.fuse(base64).decode(FilterHelper.encode(filters)!);

      // Assert
      expect(plain, contains('"id":"kept"'));
      expect(plain, isNot(contains('noOperator')));
    });

    test('should drop entries that have an operator but no value', () {
      // Arrange — the previously encoded shape: an operator alone was enough to
      // be included, which put a constraint-free row on the wire.
      final filters = [
        FilterData(id: 'kept', operator: FilterOperator.equal, value: 'yes'),
        FilterData(id: 'noValue', operator: FilterOperator.equal, value: null),
      ];

      // Act
      final plain = utf8.fuse(base64).decode(FilterHelper.encode(filters)!);

      // Assert
      expect(plain, contains('"id":"kept"'));
      expect(plain, isNot(contains('noValue')));
    });

    test('should drop entries whose value is an empty string', () {
      // Arrange — a field and operator chosen before the user typed anything.
      final filters = [
        FilterData(id: 'kept', operator: FilterOperator.equal, value: 'yes'),
        FilterData(id: 'emptyValue', operator: FilterOperator.equal, value: ''),
      ];

      // Act
      final plain = utf8.fuse(base64).decode(FilterHelper.encode(filters)!);

      // Assert
      expect(plain, contains('"id":"kept"'));
      expect(plain, isNot(contains('emptyValue')));
    });

    test('should drop placeholder any-operator entries', () {
      // Arrange — `any` matches everything, so it constrains nothing.
      final filters = [
        FilterData(id: 'kept', operator: FilterOperator.equal, value: 'yes'),
        FilterData(id: 'anyOp', operator: FilterOperator.any, value: 'ignored'),
      ];

      // Act
      final plain = utf8.fuse(base64).decode(FilterHelper.encode(filters)!);

      // Assert
      expect(plain, contains('"id":"kept"'));
      expect(plain, isNot(contains('anyOp')));
    });

    test('should require both an operator and a value, not either alone', () {
      // Arrange — the conjunction stated as one case: each rejected row fails
      // exactly one half of the rule, so neither half can be dropped silently.
      final filters = [
        FilterData(id: 'both', operator: FilterOperator.equal, value: 'yes'),
        FilterData(id: 'valueOnly', operator: null, value: 'orphan'),
        FilterData(
          id: 'operatorOnly',
          operator: FilterOperator.equal,
          value: null,
        ),
      ];

      // Act
      final restored = FilterHelper.decode(FilterHelper.encode(filters));

      // Assert
      expect(restored.map((e) => e.id).toList(), ['both']);
    });

    test('should keep falsy but meaningful values such as zero and false', () {
      // Arrange — guards against a truthiness-style check replacing the explicit
      // null/empty test. Zero and false are legitimate constraints.
      final filters = [
        FilterData(id: 'zero', operator: FilterOperator.equal, value: 0),
        FilterData(id: 'flag', operator: FilterOperator.equal, value: false),
      ];

      // Act
      final restored = FilterHelper.decode(FilterHelper.encode(filters));

      // Assert
      expect(restored.map((e) => e.id).toList(), ['zero', 'flag']);
    });

    test('should round-trip through decode preserving ids and operators', () {
      // Arrange
      final filters = canonicalFilters();

      // Act
      final restored = FilterHelper.decode(FilterHelper.encode(filters));

      // Assert
      expect(restored.map((e) => e.id).toList(), [
        'status',
        'amount',
        'created',
        'sort',
      ]);
      expect(restored.map((e) => e.operator).toList(), [
        FilterOperator.equal,
        FilterOperator.greaterThan,
        FilterOperator.between,
        FilterOperator.sort,
      ]);
    });
  });

  group('FilterHelper.decode', () {
    test('should return an empty list for a null payload', () {
      // Arrange, Act & Assert
      expect(FilterHelper.decode(null), isEmpty);
    });

    test('should return an empty list for a non-base64 payload', () {
      // Arrange, Act & Assert — must not throw out of a published API.
      expect(FilterHelper.decode('not base64 at all !!!'), isEmpty);
    });

    test('should return an empty list for base64 that is not JSON', () {
      // Arrange
      final payload = utf8.fuse(base64).encode('this is not json');

      // Act & Assert
      expect(FilterHelper.decode(payload), isEmpty);
    });

    test('should return an empty list when the JSON root is not a list', () {
      // Arrange — a JSON object parses cleanly but is the wrong shape.
      final payload = utf8.fuse(base64).encode('{"id":"status"}');

      // Act & Assert
      expect(FilterHelper.decode(payload), isEmpty);
    });

    test('should skip malformed entries instead of discarding the payload', () {
      // Arrange — one good entry beside a primitive and a bad-shaped map.
      final payload = utf8
          .fuse(base64)
          .encode(
            '[{"id":"good","type":"string","operator":"equal",'
            '"value":"v","index":0},"junk",42]',
          );

      // Act
      final restored = FilterHelper.decode(payload);

      // Assert
      expect(restored, hasLength(1));
      expect(restored.first.id, 'good');
    });

    test('should decode a well-formed payload', () {
      // Arrange — positive control: every negative test above would also pass
      // if decode returned an empty list unconditionally.
      // Act
      final restored = FilterHelper.decode(canonicalEncoded);

      // Assert
      expect(restored, hasLength(4));
      expect(restored.first.id, 'status');
    });
  });

  group('FilterHelper.valueFromType', () {
    test('should return the value unchanged when it is null', () {
      // Arrange, Act & Assert
      expect(
        FilterHelper.valueFromType(
          dataType: InputDataType.date,
          sqlQueryType: SQLQueryType.sql,
          value: null,
        ),
        isNull,
      );
    });

    test('should serialize a date value as a quoted UTC yyyy-MM-dd string', () {
      // Arrange
      final date = DateTime.utc(2024, 3, 7, 18, 45);

      // Act
      final result = FilterHelper.valueFromType(
        dataType: InputDataType.date,
        sqlQueryType: SQLQueryType.sql,
        value: date,
      );

      // Assert
      expect(result, '"2024-03-07"');
    });

    test('should drop time-of-day information from the serialized date', () {
      // Arrange — a late-day timestamp must still format to its calendar date.
      final date = DateTime.utc(2024, 12, 31, 23, 59, 59);

      // Act
      final result = FilterHelper.valueFromType(
        dataType: InputDataType.date,
        sqlQueryType: SQLQueryType.sql,
        value: date,
      );

      // Assert
      expect(result, '"2024-12-31"');
    });
  });

  group('FilterHelper sort order round-trip', () {
    /// Builds a single sort filter so each test varies only the sort pair.
    List<FilterData> sortFilters(dynamic field, dynamic order) => [
      FilterData(
        id: 'sort',
        type: InputDataType.string,
        operator: FilterOperator.sort,
        value: [field, order],
        index: 0,
      ),
    ];

    test('should encode a sort filter whose order is a FilterOrder enum', () {
      // Arrange
      final filters = sortFilters('created', FilterOrder.desc);

      // Act
      final encoded = FilterHelper.encode(filters);

      // Assert — a null payload means the whole filter set was discarded and
      // the query would run unfiltered.
      expect(
        encoded,
        isNotNull,
        reason: 'an enum sort order must not discard the encoded payload',
      );
    });

    test('should decode an enum sort order back to its direction name', () {
      // Arrange
      final filters = sortFilters('created', FilterOrder.desc);

      // Act
      final decoded = FilterHelper.decode(FilterHelper.encode(filters));

      // Assert
      expect(decoded, hasLength(1));
      expect(decoded.first.value, ['created', 'desc']);
    });

    test('should decode a string sort order back to its direction name', () {
      // Arrange — positive control. Proves these assertions can observe a
      // success, so the enum cases above are not passing vacuously.
      final filters = sortFilters('created', 'asc');

      // Act
      final decoded = FilterHelper.decode(FilterHelper.encode(filters));

      // Assert
      expect(decoded, hasLength(1));
      expect(decoded.first.value, ['created', 'asc']);
    });

    test('should encode an enum sort order identically to its string name', () {
      // Arrange — the wire format must not fork by the caller's argument type.
      final withEnum = sortFilters('created', FilterOrder.desc);
      final withString = sortFilters('created', 'desc');

      // Act
      final encodedEnum = FilterHelper.encode(withEnum);
      final encodedString = FilterHelper.encode(withString);

      // Assert
      expect(encodedEnum, encodedString);
    });

    test('should preserve a dotted sort field alongside an enum order', () {
      // Arrange — the sort field is a document path and must survive intact.
      // Normalizing it the way the order is normalized would truncate it to
      // its last segment.
      final filters = sortFilters('sentiment.text', FilterOrder.asc);

      // Act
      final decoded = FilterHelper.decode(FilterHelper.encode(filters));

      // Assert
      expect(decoded, hasLength(1));
      expect(decoded.first.value, ['sentiment.text', 'asc']);
    });

    test('should keep other filters when a sort order is an enum', () {
      // Arrange — the user-visible symptom of an unencodable sort value is
      // that every unrelated constraint disappears with it.
      final filters = [
        FilterData(
          id: 'status',
          type: InputDataType.string,
          operator: FilterOperator.equal,
          value: 'active',
          index: 0,
        ),
        ...sortFilters('created', FilterOrder.desc),
      ];

      // Act
      final decoded = FilterHelper.decode(FilterHelper.encode(filters));

      // Assert
      expect(decoded.map((e) => e.id), containsAll(['status', 'sort']));
    });

    /// Parameterizes every `whereIn` / `whereNotIn` case so the two operators
    /// are exercised through identical code paths and cannot drift apart.
    ///
    /// `whereIn` and `whereNotIn` share the same multi-value shape: a non-empty
    /// list of values compared with `IN` / `NOT IN` in SQL and with list
    /// containment in memory. Both are covered here so a change to one operator
    /// that is not mirrored in the other fails this suite.
    for (final entry in const <(String, FilterOperator, String, String)>[
      ('whereIn', FilterOperator.whereIn, 'IN', 'in'),
      ('whereNotIn', FilterOperator.whereNotIn, 'NOT IN', 'not in'),
    ]) {
      final (operatorName, operator, sqlToken, label) = entry;

      group('$operatorName SQL generation', () {
        test('toSQL should generate field $sqlToken (val1, val2) for a '
            'string list', () {
          // Arrange
          final filters = [
            FilterData(
              id: 'status',
              type: InputDataType.string,
              operator: operator,
              value: ['active', 'pending'],
            ),
          ];

          // Act
          final sql = FilterHelper.toSQL(table: 'users', filterData: filters);

          // Assert
          expect(sql, isNotNull);
          expect(sql!, contains('status'));
          expect(sql, contains(sqlToken));
          expect(sql, contains('"active"'));
          expect(sql, contains('"pending"'));
        });

        test('toSQL should handle int values without quotes', () {
          // Arrange
          final filters = [
            FilterData(
              id: 'role_id',
              type: InputDataType.int,
              operator: operator,
              value: [0, -1],
            ),
          ];

          // Act
          final sql = FilterHelper.toSQL(
            table: 'accounts',
            filterData: filters,
          );

          // Assert
          expect(sql, isNotNull);
          expect(sql, contains('role_id $sqlToken'));
          expect(sql, contains('0'));
          expect(sql, contains('-1'));
        });

        test('toSQL should render DateTime values as ISO strings', () {
          // Arrange
          final dt = DateTime.utc(2024, 6, 15);
          final filters = [
            FilterData(
              id: 'created_date',
              type: InputDataType.date,
              operator: operator,
              value: [dt],
            ),
          ];

          // Act
          final sql = FilterHelper.toSQL(table: 'events', filterData: filters);

          // Assert
          expect(sql, isNotNull);
          expect(sql, contains(sqlToken));
          expect(sql, contains('2024-06-15'));
        });

        test('toSQL should skip silently when the list is empty', () {
          // Arrange
          final filters = [
            FilterData(
              id: 'x',
              type: InputDataType.string,
              operator: operator,
              value: <dynamic>[],
            ),
          ];

          // Act
          final sql = FilterHelper.toSQL(table: 'items', filterData: filters);

          // Assert — an empty list constrains nothing, so the query skeleton is
          // returned without a WHERE clause.
          expect(sql, isNotNull);
          expect(sql, contains('select * from `items`'));
        });

        test('toSQL should drop the predicate for an empty list in every '
            'dialect', () {
          // Arrange — the empty list is cleared before it reaches the query
          // builder, so no dialect renders `IN ()` / `NOT IN ()`. Every dialect
          // therefore returns the same unconstrained skeleton, and an empty
          // list matches everything in SQL for both operators.
          final filters = [
            FilterData(
              id: 'x',
              type: InputDataType.string,
              operator: operator,
              value: <dynamic>[],
            ),
          ];

          // Act
          final results = {
            for (final dialect in SQLQueryType.values)
              dialect: FilterHelper.toSQL(
                table: 'items',
                filterData: filters,
                sqlQueryType: dialect,
              ),
          };

          // Assert
          for (final sql in results.values) {
            expect(sql, isNotNull);
            expect(sql, isNot(contains(sqlToken)));
            expect(sql, contains('select * from `items`'));
          }
        });

        test('toSQL should drop the predicate for an all-placeholder list', () {
          // Arrange — the multi-value editor seeds a blank row, so an all-null
          // list is a routine intermediate state. Once the placeholders are
          // discarded there is no member left to render, so the predicate is
          // dropped exactly as for an empty list rather than emitting
          // `IN (null)`.
          final filters = [
            FilterData(
              id: 'x',
              type: InputDataType.string,
              operator: operator,
              value: <dynamic>[null, null],
            ),
          ];

          // Act
          final results = {
            for (final dialect in SQLQueryType.values)
              dialect: FilterHelper.toSQL(
                table: 'items',
                filterData: filters,
                sqlQueryType: dialect,
              ),
          };

          // Assert
          for (final sql in results.values) {
            expect(sql, isNotNull);
            expect(sql, isNot(contains(sqlToken)));
            expect(sql, isNot(contains('null')));
            expect(sql, contains('select * from `items`'));
          }
        });

        test('toSQL should discard null placeholders from a date list', () {
          // Arrange — a null placeholder reaching the date literal builder would
          // throw, so a partially filled date row must not reach it at all. The
          // surviving instant alone decides the rendered predicate.
          final dt = DateTime.utc(2024, 3, 1);
          final filters = [
            FilterData(
              id: 'ts',
              type: InputDataType.date,
              operator: operator,
              value: <dynamic>[null, dt],
            ),
          ];

          // Act
          final sql = FilterHelper.toSQL(
            table: 'logs',
            filterData: filters,
            sqlQueryType: SQLQueryType.sql,
          );

          // Assert
          expect(sql, isNotNull);
          expect(sql, contains('"2024-03-01"'));
          expect(sql, isNot(contains('null')));
        });

        test('toSQL bigQuery wraps date values in DATE()', () {
          // Arrange
          final dt = DateTime.utc(2024, 3, 1);
          final filters = [
            FilterData(
              id: 'ts',
              type: InputDataType.date,
              operator: operator,
              value: [dt],
            ),
          ];

          // Act
          final sql = FilterHelper.toSQL(
            table: 'logs',
            filterData: filters,
            sqlQueryType: SQLQueryType.bigQuery,
          );

          // Assert
          expect(sql, isNotNull);
          expect(sql, contains('DATE("2024-03-01")'));
        });

        test(
          'toSQL openSearch keeps the $sqlToken token and quotes strings',
          () {
            // Arrange
            final filters = [
              FilterData(
                id: 'tag',
                type: InputDataType.text,
                operator: operator,
                value: ['spam', 'abuse'],
              ),
            ];

            // Act
            final sql = FilterHelper.toSQL(
              table: 'posts',
              filterData: filters,
              sqlQueryType: SQLQueryType.openSearch,
            );

            // Assert
            expect(sql, isNotNull);
            expect(sql, contains(sqlToken));
            // valueFromType wraps strings in double quotes for OpenSearch.
            expect(sql, contains('"spam"'));
            expect(sql, contains('"abuse"'));
          },
        );

        test('toSQL should reject a non-list membership value instead of '
            'dropping the predicate', () {
          // Arrange — a scalar where a list is expected is malformed. Omitting
          // the predicate would silently widen the query to the whole table
          // while the caller believes a constraint was applied, so the
          // malformed shape is reported instead.
          final filters = [
            FilterData(
              id: 'status',
              type: InputDataType.string,
              operator: operator,
              value: 'active',
            ),
          ];

          // Act / Assert
          expect(
            () => FilterHelper.toSQL(table: 'users', filterData: filters),
            throwsArgumentError,
          );
        });

        test('toSQL should reject a non-list membership value in every '
            'dialect', () {
          // Arrange — the rejection must not depend on the dialect, otherwise a
          // caller could obtain an unfiltered query by switching dialect.
          final filters = [
            FilterData(
              id: 'role_id',
              type: InputDataType.int,
              operator: operator,
              value: 7,
            ),
          ];

          // Act / Assert
          for (final dialect in SQLQueryType.values) {
            expect(
              () => FilterHelper.toSQL(
                table: 'accounts',
                filterData: filters,
                sqlQueryType: dialect,
              ),
              throwsArgumentError,
              reason: 'dialect $dialect must not swallow the malformed value',
            );
          }
        });

        test('toSQL should reject a non-list membership value alongside a '
            'valid filter', () {
          // Arrange — the malformed row must not be skipped while the sibling
          // filter still narrows the query: that would return rows the caller
          // explicitly excluded.
          final filters = [
            FilterData(
              id: 'tenant',
              type: InputDataType.string,
              operator: FilterOperator.equal,
              value: 'acme',
            ),
            FilterData(
              id: 'status',
              type: InputDataType.string,
              operator: operator,
              value: 'active',
            ),
          ];

          // Act / Assert
          expect(
            () => FilterHelper.toSQL(table: 'users', filterData: filters),
            throwsArgumentError,
          );
        });

        test(
          'toSQL should keep a null-valued membership shell unconstrained',
          () {
            // Arrange — an unfinished row has no value yet. It describes no
            // constraint, so it is dropped rather than rejected: rejecting it
            // would break the editor's intermediate state.
            final filters = [
              FilterData(
                id: 'status',
                type: InputDataType.string,
                operator: operator,
                value: null,
              ),
            ];

            // Act
            final sql = FilterHelper.toSQL(table: 'users', filterData: filters);

            // Assert
            expect(sql, isNotNull);
            expect(sql, isNot(contains(sqlToken)));
            expect(sql, contains('select * from `users`'));
          },
        );

        test('toSQLEncoded should reject a non-list membership value', () {
          // Arrange — the encoded entry point must not hide the rejection
          // behind a base64 payload, which would widen the query the same way.
          final filters = [
            FilterData(
              id: 'status',
              type: InputDataType.string,
              operator: operator,
              value: 'active',
            ),
          ];

          // Act / Assert
          expect(
            () =>
                FilterHelper.toSQLEncoded(table: 'users', filterData: filters),
            throwsArgumentError,
          );
        });
      });

      group('$operatorName encoding / decoding', () {
        test('encode should include a non-empty list', () {
          // Arrange
          final filters = [
            FilterData(
              id: 'category',
              type: InputDataType.string,
              operator: operator,
              value: ['draft', 'archived'],
            ),
          ];

          // Act
          final encoded = FilterHelper.encode(filters);

          // Assert
          expect(encoded, isNotNull);
          expect(encoded!.isNotEmpty, isTrue);
        });

        test('decode should round-trip a string list value', () {
          // Arrange
          final originalFilters = [
            FilterData(
              id: 'lang',
              type: InputDataType.string,
              operator: operator,
              value: ['en', 'es'],
            ),
          ];

          // Act
          final encoded = FilterHelper.encode(originalFilters);
          final decoded = FilterHelper.decode(encoded!);

          // Assert
          expect(decoded, hasLength(1));
          expect(decoded[0].operator, operator);
          expect(decoded[0].value, containsAll(['en', 'es']));
        });

        test('encode should keep an empty list payload', () {
          // Arrange
          final filters = [
            FilterData(
              id: 'x',
              type: InputDataType.string,
              operator: operator,
              value: <dynamic>[],
            ),
          ];

          // Act
          final encoded = FilterHelper.encode(filters);

          // Assert — _isEncodable rejects empty Strings but allows empty Lists.
          expect(encoded, isNotNull);
        });
      });

      group('FilterHelper.filter inclusion with $operatorName', () {
        test('filter should include entries with a non-null value', () {
          // Arrange — filter() excludes entries with a null operator; value
          // nullity does not matter. One entry without an operator (excluded)
          // and one with the operator + value (included).
          final allFilters = [
            FilterData(id: 'a', type: InputDataType.string),
            FilterData(
              id: 'b',
              type: InputDataType.string,
              operator: operator,
              value: ['x'],
            ),
          ];

          // Act
          const strict = false;
          final result = FilterHelper.filter(
            filters: allFilters,
            strict: strict,
          );

          // Assert
          expect(result, hasLength(1));
          expect(result[0].operator, operator);
        });
      });

      group('FilterHelper.filterJSON in-memory $operatorName', () {
        test('should filter string rows by list containment', () {
          // Arrange
          final filters = [
            FilterData(
              id: 'status',
              type: InputDataType.string,
              operator: operator,
              value: ['banned', 'suspended'],
            ),
          ];
          final data = [
            {'status': 'active'},
            {'status': 'banned'},
            {'status': 'suspended'},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          final matched = result.map((e) => e['status']).toList();
          if (operator == FilterOperator.whereIn) {
            expect(matched, containsAll(<dynamic>['banned', 'suspended']));
            expect(result, hasLength(2));
          } else {
            expect(matched, <dynamic>['active']);
            expect(result, hasLength(1));
          }
        });

        test('should treat an empty list as no constraint at all', () {
          // Arrange — an empty list carries no member to compare against, so it
          // describes no constraint. Both operators therefore keep every row,
          // matching `toSQL`, which drops the predicate for the same input and
          // returns the unconstrained query. The two paths must agree: a list
          // that constrains nothing in SQL cannot filter rows out in memory.
          final filters = [
            FilterData(
              id: 'status',
              type: InputDataType.string,
              operator: operator,
              value: <dynamic>[],
            ),
          ];
          final data = [
            {'status': 'active'},
            {'status': 'banned'},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          expect(result, hasLength(2));
          expect(
            result.map((e) => e['status']),
            containsAll(<dynamic>['active', 'banned']),
          );
        });

        test('should treat an all-placeholder list as no constraint at all', () {
          // Arrange — the multi-value editor seeds a blank row, so a list whose
          // only members are null placeholders is a routine intermediate state.
          // Once the placeholders are discarded there is no member left to
          // compare against, so the filter constrains nothing and both operators
          // keep every row.
          final filters = [
            FilterData(
              id: 'status',
              type: InputDataType.string,
              operator: operator,
              value: <dynamic>[null, null],
            ),
          ];
          final data = [
            {'status': 'active'},
            {'status': 'banned'},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          expect(result, hasLength(2));
        });

        test('should discard null placeholders and compare the real members', () {
          // Arrange — a blank row alongside a real member. The placeholder must
          // be dropped rather than compared, so the surviving member decides the
          // result exactly as it would in a list with no placeholders.
          final filters = [
            FilterData(
              id: 'status',
              type: InputDataType.string,
              operator: operator,
              value: <dynamic>[null, 'banned'],
            ),
          ];
          final data = [
            {'status': 'active'},
            {'status': 'banned'},
            {'status': 'suspended'},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          final matched = result.map((e) => e['status']).toList();
          if (operator == FilterOperator.whereIn) {
            expect(matched, <dynamic>['banned']);
          } else {
            expect(matched, <dynamic>['active', 'suspended']);
          }
        });

        test('should filter numeric rows by list containment', () {
          // Arrange
          final filters = [
            FilterData(
              id: 'role_id',
              type: InputDataType.int,
              operator: operator,
              value: [0, -1],
            ),
          ];
          final data = [
            {'role_id': 1},
            {'role_id': 0},
            {'role_id': -1},
            {'role_id': 2},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          final matched = result.map((e) => e['role_id']).toList();
          if (operator == FilterOperator.whereIn) {
            expect(matched, containsAll(<dynamic>[0, -1]));
            expect(result, hasLength(2));
          } else {
            expect(matched, containsAll(<dynamic>[1, 2]));
            expect(result, hasLength(2));
          }
        });

        test('should filter DateTime rows by list membership', () {
          // Arrange — a date column must honour the same membership contract as
          // every other type: `IN` keeps the listed instants, `NOT IN` drops
          // them and keeps everything else.
          final filters = [
            FilterData(
              id: 'created_at',
              type: InputDataType.dateTime,
              operator: operator,
              value: [DateTime.utc(2026, 1, 1), DateTime.utc(2026, 1, 3)],
            ),
          ];
          final data = [
            {'created_at': DateTime.utc(2026, 1, 1)},
            {'created_at': DateTime.utc(2026, 1, 2)},
            {'created_at': DateTime.utc(2026, 1, 3)},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          final matched = result.map((e) => e['created_at']).toList();
          if (operator == FilterOperator.whereIn) {
            expect(matched, <dynamic>[
              DateTime.utc(2026, 1, 1),
              DateTime.utc(2026, 1, 3),
            ]);
          } else {
            expect(matched, <dynamic>[DateTime.utc(2026, 1, 2)]);
          }
        });

        test('should treat an empty date list as no constraint at all', () {
          // Arrange — an empty list carries no instant to compare against, so
          // both operators keep every row, matching `toSQL` dropping the
          // predicate. The date branch must agree with the generic branch.
          final filters = [
            FilterData(
              id: 'created_at',
              type: InputDataType.date,
              operator: operator,
              value: <dynamic>[],
            ),
          ];
          final data = [
            {'created_at': DateTime.utc(2026, 1, 1)},
            {'created_at': DateTime.utc(2026, 1, 2)},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          expect(result, hasLength(2));
        });

        test('should treat a malformed scalar date value as a non-match', () {
          // Arrange — a scalar where a list is expected must not match anything
          // (and must not throw) for either membership operator.
          final filters = [
            FilterData(
              id: 'created_at',
              type: InputDataType.date,
              operator: operator,
              value: DateTime.utc(2026, 1, 1),
            ),
          ];
          final data = [
            {'created_at': DateTime.utc(2026, 1, 1)},
            {'created_at': DateTime.utc(2026, 1, 2)},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert — a non-list value cannot express membership, so the filter
          // matches nothing rather than silently falling back to substring
          // matching on the string form of a [DateTime].
          expect(result, isEmpty);
        });

        test('should skip rows with a null or missing value', () {
          // Arrange — a null-valued filter entry never compares anything, so
          // it must not count toward the match total. A row that was never
          // genuinely compared is excluded, exactly as `col IN (...)` and
          // `col NOT IN (...)` are unknown against a null column in SQL.
          final filters = [
            FilterData(
              id: 'score',
              type: InputDataType.int,
              operator: operator,
              value: [1],
            ),
          ];
          final data = [
            {'score': 1},
            {'score': null},
            <String, dynamic>{},
            {'score': 2},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          if (operator == FilterOperator.whereIn) {
            expect(result, <dynamic>[
              {'score': 1},
            ]);
          } else {
            expect(result, <dynamic>[
              {'score': 2},
            ]);
          }
        });

        test('should keep a null-valued entry from hiding every row', () {
          // Arrange — two entries, one matching and one whose value is null.
          // A null-valued entry is an unfinished row in the filter editor, not
          // a constraint the user expressed. Treating it as an unsatisfiable
          // constraint would hide every row while the filter is still being
          // filled in, so it is skipped without counting toward the match total
          // and the matching entry alone decides the result.
          final filters = [
            FilterData(
              id: 'country',
              type: InputDataType.string,
              operator: FilterOperator.equal,
              value: 'US',
            ),
            FilterData(
              id: 'name',
              type: InputDataType.string,
              operator: FilterOperator.equal,
              value: null,
            ),
          ];
          final data = [
            {'country': 'US', 'name': 'ada'},
            {'country': 'US', 'name': null},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          expect(result, hasLength(2));
        });

        test('should keep a lone null-valued entry from hiding every row', () {
          // Arrange — a single entry still being filled in. It expresses no
          // constraint, so the dataset passes through unchanged rather than
          // being emptied.
          final filters = [
            FilterData(
              id: 'country',
              type: InputDataType.string,
              operator: FilterOperator.equal,
              value: null,
            ),
          ];
          final data = [
            {'country': 'US'},
            {'country': 'DE'},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          expect(result, hasLength(2));
        });

        test('should match an equivalent instant across UTC and local', () {
          // Arrange — `DateTime.==` also compares the UTC flag, so the same
          // moment expressed in local time would never equal a UTC member.
          // Membership is about the instant, not its representation.
          final instant = DateTime.utc(2026, 1, 1, 12);
          final filters = [
            FilterData(
              id: 'created_at',
              type: InputDataType.dateTime,
              operator: operator,
              value: [instant],
            ),
          ];
          final data = [
            {'created_at': instant.toLocal()},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          if (operator == FilterOperator.whereIn) {
            expect(result, hasLength(1));
          } else {
            expect(result, isEmpty);
          }
        });

        test('should ignore null and non-DateTime list members', () {
          // Arrange — the multi-value editor starts a row blank, so a null
          // member is routine. It never matches, and it must not throw.
          final filters = [
            FilterData(
              id: 'created_at',
              type: InputDataType.dateTime,
              operator: operator,
              value: [null, DateTime.utc(2026, 1, 1)],
            ),
          ];
          final data = [
            {'created_at': DateTime.utc(2026, 1, 1)},
            {'created_at': DateTime.utc(2026, 1, 2)},
          ];

          // Act
          final result = FilterHelper.filterJSON(filters: filters, data: data);

          // Assert
          final matched = result.map((e) => e['created_at']).toList();
          if (operator == FilterOperator.whereIn) {
            expect(matched, <dynamic>[DateTime.utc(2026, 1, 1)]);
          } else {
            expect(matched, <dynamic>[DateTime.utc(2026, 1, 2)]);
          }
        });
      });
    }

    group('FilterHelper.filter exclusion with a shell entry', () {
      test('filter should exclude a shell entry that has no operator', () {
        // Arrange — a filter shell created by the UI without a selected operator.
        final allFilters = [FilterData(id: 'b', type: InputDataType.string)];

        // Act
        final result = FilterHelper.filter(filters: allFilters);

        // Assert
        expect(result, isEmpty);
      });
    });

    group('FilterHelper.filterJSON null-valued shell regression', () {
      test('should leave unrelated operators untouched by a null entry', () {
        // Arrange — every non-membership operator must keep the historical
        // behaviour when its own value is null: the row is skipped without
        // counting toward the match total, so the remaining entries decide the
        // result. Only membership operators carry the null/missing *row* value
        // correction, and only when they have a real list to compare against.
        final data = [
          {'country': 'US', 'name': 'ada', 'age': 30},
          {'country': 'US', 'name': 'bob', 'age': 40},
        ];

        // Act / Assert — each unrelated operator paired with a null-valued shell
        // keeps both rows.
        for (final operator in <FilterOperator>[
          FilterOperator.equal,
          FilterOperator.notEqual,
          FilterOperator.contains,
          FilterOperator.greaterThan,
          FilterOperator.lessThan,
          FilterOperator.greaterThanOrEqual,
          FilterOperator.lessThanOrEqual,
          FilterOperator.between,
          FilterOperator.sort,
        ]) {
          final filters = [
            FilterData(
              id: 'country',
              type: InputDataType.string,
              operator: FilterOperator.equal,
              value: 'US',
            ),
            FilterData(
              id: 'name',
              type: InputDataType.string,
              operator: operator,
              value: null,
            ),
          ];

          final result = FilterHelper.filterJSON(filters: filters, data: data);

          expect(
            result,
            hasLength(2),
            reason: 'a null-valued $operator shell must not hide rows',
          );
        }
      });

      test('should keep prior behaviour for a null-valued shell alone', () {
        // Arrange — a single unfinished entry for a non-membership operator.
        final data = [
          {'name': 'ada'},
          {'name': 'bob'},
        ];

        // Act / Assert
        for (final operator in <FilterOperator>[
          FilterOperator.equal,
          FilterOperator.contains,
          FilterOperator.between,
        ]) {
          final filters = [
            FilterData(
              id: 'name',
              type: InputDataType.string,
              operator: operator,
              value: null,
            ),
          ];

          final result = FilterHelper.filterJSON(filters: filters, data: data);

          expect(result, hasLength(2), reason: 'null-valued $operator shell');
        }
      });

      test('should keep the null/missing row correction for membership only', () {
        // Arrange — a membership filter with a real list value. Rows whose
        // column is null or absent are not comparable, so they are excluded for
        // both operators, exactly as `col IN (...)` and `col NOT IN (...)` are
        // unknown against a null column in SQL. This is the only case the
        // correction applies to.
        final data = [
          {'score': 1},
          {'score': null},
          <String, dynamic>{},
          {'score': 2},
        ];

        // Act / Assert
        final inResult = FilterHelper.filterJSON(
          filters: [
            FilterData(
              id: 'score',
              type: InputDataType.int,
              operator: FilterOperator.whereIn,
              value: [1, 2],
            ),
          ],
          data: data,
        );
        expect(inResult, hasLength(2));

        final notInResult = FilterHelper.filterJSON(
          filters: [
            FilterData(
              id: 'score',
              type: InputDataType.int,
              operator: FilterOperator.whereNotIn,
              value: [1],
            ),
          ],
          data: data,
        );
        expect(notInResult, <dynamic>[
          {'score': 2},
        ]);
      });

      test('should keep prior behaviour for a non-list membership value', () {
        // Arrange — a scalar where a list is expected is a malformed membership
        // filter. `whereIn` has always fallen back to a substring match for a
        // non-list value, and that behaviour is preserved so existing callers
        // are unaffected; `whereNotIn` is new and simply matches nothing for the
        // same shape rather than throwing.
        final data = [
          {'name': 'ada'},
          {'name': 'bob'},
        ];

        // Act / Assert
        final inResult = FilterHelper.filterJSON(
          filters: [
            FilterData(
              id: 'name',
              type: InputDataType.string,
              operator: FilterOperator.whereIn,
              value: 'ad',
            ),
          ],
          data: data,
        );
        expect(inResult, <dynamic>[
          {'name': 'ada'},
        ]);

        final notInResult = FilterHelper.filterJSON(
          filters: [
            FilterData(
              id: 'name',
              type: InputDataType.string,
              operator: FilterOperator.whereNotIn,
              value: 'ad',
            ),
          ],
          data: data,
        );
        expect(notInResult, isEmpty);
      });
    });
  });
}
