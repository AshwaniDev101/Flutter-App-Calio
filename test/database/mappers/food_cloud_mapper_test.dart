import 'package:calio/database/mappers/food_cloud_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FoodCloudMapper', () {
    test('parses modern foodStats depository payload', () {
      final parsed = FoodCloudMapper.parseDepositoryFood({
        'id': 'dep-1',
        'name': '  Paneer  ',
        'description': 'Fresh',
        'foodStats': {
          'calories': 265,
          'measurementValue': 100,
          'measurementType': 'g',
          'price': 80.5,
          'currency': '₹',
        },
        'version': 4,
        'updatedAt': '2026-12-10T10:00:00.000',
        'lastUpdatedAt': '2026-12-10T11:00:00.000',
      });

      expect(parsed, isNotNull);
      expect(parsed!.uuid, 'dep-1');
      expect(parsed.name, 'Paneer');
      expect(parsed.description, 'Fresh');
      expect(parsed.calories, 265.0);
      expect(parsed.measurementValue, 100.0);
      expect(parsed.measurementType, 'g');
      expect(parsed.price, 80.5);
      expect(parsed.currency, '₹');
      expect(parsed.version, 4);
      // Prefers server lastUpdatedAt over client updatedAt
      expect(parsed.updatedAt, DateTime.parse('2026-12-10T11:00:00.000'));
    });

    test('falls back to legacy flat fields, weight, count, and globalFoodId', () {
      final parsed = FoodCloudMapper.parseConsumedFood({
        'uuid': 'con-1',
        'globalFoodId': 'legacy-food-1',
        'name': 'Dal',
        'count': 2,
        'calories': 180,
        'weight': 150,
        'consumedAt': '2026-12-11T12:30:00.000',
      });

      expect(parsed, isNotNull);
      expect(parsed!.uuid, 'con-1');
      expect(parsed.depositoryFoodId, 'legacy-food-1');
      expect(parsed.quantity, 2.0);
      expect(parsed.calories, 180.0);
      expect(parsed.measurementValue, 150.0);
      expect(parsed.measurementType, 'g');
      expect(parsed.currency, '₹');
      expect(parsed.version, isNull);
    });

    test('allows tombstones with empty name while skipping active empty-name docs', () {
      final skipped = FoodCloudMapper.parseConsumedFood({
        'id': 'empty-active',
        'name': '   ',
        'quantity': 1,
      });
      expect(skipped, isNull);

      final tombstone = FoodCloudMapper.parseConsumedFood({
        'id': 'tomb-1',
        'isHardDeleted': true,
        'version': 7,
      });
      expect(tombstone, isNotNull);
      expect(tombstone!.isHardDeleted, isTrue);
      expect(tombstone.version, 7);
    });

    test('truncates oversized names to 255 characters', () {
      final parsed = FoodCloudMapper.parseDepositoryFood({
        'id': 'long-1',
        'name': 'X' * 300,
      });
      expect(parsed, isNotNull);
      expect(parsed!.name.length, 255);
    });
  });
}
