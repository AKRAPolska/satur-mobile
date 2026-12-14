import 'package:flutter_test/flutter_test.dart';
import 'package:satur_app/features/catalog/domain/product_summary.dart';
import 'package:satur_app/features/catalog/presentation/home/home_feed.dart';

ProductSummary _product({
  required String code,
  required DateTime createdAt,
  int price = 1000,
  int? original,
}) {
  return ProductSummary(
    code: code,
    name: code,
    priceGross: price,
    originalPriceGross: original,
    createdAt: createdAt,
  );
}

void main() {
  test('newest rail is the later createdAt half, recommended prefers discounts', () {
    final older = DateTime.utc(2026, 1, 1);
    final newer = DateTime.utc(2026, 6, 1);
    final feed = splitHomeFeed([
      _product(code: 'old-full', createdAt: older, price: 1000),
      _product(code: 'new', createdAt: newer, price: 1000),
      _product(code: 'old-sale', createdAt: older, original: 2000),
    ]);

    expect(feed.newest.map((p) => p.code), ['new', 'old-full']);
    expect(feed.recommended.map((p) => p.code), ['old-sale']);
  });

  test('a single product stays on the newest rail only', () {
    final feed = splitHomeFeed([
      _product(code: 'only', createdAt: DateTime.utc(2026, 1, 1)),
    ]);

    expect(feed.newest, hasLength(1));
    expect(feed.recommended, isEmpty);
  });
}
