import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:satur_app/core/result/result.dart';
import 'package:satur_app/features/catalog/domain/catalog_failure.dart';
import 'package:satur_app/features/catalog/domain/catalog_repository.dart';
import 'package:satur_app/features/catalog/domain/product_detail.dart';
import 'package:satur_app/features/catalog/domain/product_list_page.dart';
import 'package:satur_app/features/catalog/domain/product_summary.dart';
import 'package:satur_app/features/catalog/presentation/home/home_cubit.dart';
import 'package:satur_app/features/catalog/presentation/home/home_screen.dart';

class _FakeCatalog implements CatalogRepository {
  _FakeCatalog(this.result);

  final Result<ProductListPage, CatalogFailure> result;

  @override
  Future<Result<ProductListPage, CatalogFailure>> fetchProducts({
    required int page,
    int itemsPerPage = 20,
    String? filter,
  }) async {
    return result.when(
      success: (pageResult) {
        final items = switch (filter) {
          'newest' => pageResult.items.take(1).toList(),
          'discounted' => pageResult.items.skip(1).toList(),
          _ => pageResult.items,
        };
        return Success(
          ProductListPage(
            items: items,
            page: pageResult.page,
            hasMore: pageResult.hasMore,
            totalItems: pageResult.totalItems,
          ),
        );
      },
      failure: (error) => Failure(error),
    );
  }

  @override
  Future<Result<ProductDetail, CatalogFailure>> fetchProduct(String code) {
    throw UnimplementedError();
  }
}

Widget _app(_FakeCatalog repo) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (context, _) => BlocProvider(
          create: (_) => HomeCubit(repo),
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: '/products',
        builder: (_, _) => const Text('offer-page'),
      ),
      GoRoute(
        path: '/products/:code',
        builder: (_, state) => Text('product-${state.pathParameters['code']}'),
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

void main() {
  testWidgets('shows both rails and opens a product', (tester) async {
    await tester.pumpWidget(
      _app(
        _FakeCatalog(
          Success(
            ProductListPage(
              items: [
                ProductSummary(
                  code: 'new',
                  name: 'Fotelik Nowy',
                  priceGross: 1000,
                  createdAt: DateTime.utc(2026, 6, 1),
                ),
                ProductSummary(
                  code: 'sale',
                  name: 'Wozek Promocja',
                  priceGross: 800,
                  originalPriceGross: 1000,
                  createdAt: DateTime.utc(2026, 1, 1),
                ),
              ],
              page: 1,
              hasMore: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nowości'), findsOneWidget);
    expect(find.text('Polecane dla Ciebie'), findsOneWidget);
    expect(find.text('Fotelik Nowy'), findsOneWidget);
    expect(find.text('Wozek Promocja'), findsOneWidget);
    expect(find.text('Wyszukaj produkt'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);

    await tester.tap(find.text('Fotelik Nowy'));
    await tester.pumpAndSettle();
    expect(find.text('product-new'), findsOneWidget);
  });

  testWidgets('Zobacz wszystkie opens the offer', (tester) async {
    await tester.pumpWidget(
      _app(
        _FakeCatalog(
          Success(
            ProductListPage(
              items: [
                ProductSummary(
                  code: 'a',
                  name: 'A',
                  createdAt: DateTime.utc(2026, 2, 1),
                ),
                ProductSummary(
                  code: 'b',
                  name: 'B',
                  createdAt: DateTime.utc(2026, 1, 1),
                ),
              ],
              page: 1,
              hasMore: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Zobacz wszystkie').first);
    await tester.pumpAndSettle();
    expect(find.text('offer-page'), findsOneWidget);
  });

  testWidgets('failure offers a retry', (tester) async {
    await tester.pumpWidget(
      _app(_FakeCatalog(const Failure(CatalogNetworkFailure('down')))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nie udało się wczytać strony głównej'), findsOneWidget);
    expect(find.text('Spróbuj ponownie'), findsOneWidget);
  });
}
