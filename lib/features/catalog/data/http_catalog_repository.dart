import 'package:satur_app/core/network/api_client.dart';
import 'package:satur_app/core/network/api_failure.dart';
import 'package:satur_app/core/network/sylius_media.dart';
import 'package:satur_app/core/result/result.dart';
import 'package:satur_app/features/catalog/domain/catalog_failure.dart';
import 'package:satur_app/features/catalog/domain/catalog_repository.dart';
import 'package:satur_app/features/catalog/domain/product_detail.dart';
import 'package:satur_app/features/catalog/domain/product_list_page.dart';
import 'package:satur_app/features/catalog/domain/product_summary.dart';

final class HttpCatalogRepository implements CatalogRepository {
  HttpCatalogRepository(this._api);

  final ApiClient _api;
  final Map<String, _VariantPrice> _priceCache = {};
  final Map<String, Future<_VariantPrice>> _priceInflight = {};

  @override
  Future<Result<ProductListPage, CatalogFailure>> fetchProducts({
    required int page,
    int itemsPerPage = 20,
    String? filter,
  }) async {
    final collection = await _api.get<Map<String, dynamic>>(
      _productCardsPath(page: page, itemsPerPage: itemsPerPage, filter: filter),
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );

    return collection.when(
      success: (body) async {
        final members = (body['hydra:member'] as List<dynamic>? ?? const [])
            .cast<dynamic>();
        final total = body['hydra:totalItems'] as int?;
        final view = body['hydra:view'] as Map<String, dynamic>?;
        final hasMore = view != null && view['hydra:next'] != null;

        final summaries = [
          for (final raw in members)
            _summaryFromProductJson(Map<String, dynamic>.from(raw as Map)),
        ];

        return Success(
          ProductListPage(
            items: summaries,
            page: page,
            hasMore: hasMore,
            totalItems: total,
          ),
        );
      },
      failure: (err) async => Failure(_mapFailure(err)),
    );
  }

  @override
  Future<Result<ProductDetail, CatalogFailure>> fetchProduct(String code) async {
    final result = await _api.get<Map<String, dynamic>>(
      syliusThumbnailPath('/api/v2/shop/products/$code'),
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );

    return result.when(
      success: (map) async {
        final prices = await _pricesFor(map['defaultVariant']);
        final images = _imageUrls(map['images']);
        final description = (map['description'] as String?)?.trim();
        final short = (map['shortDescription'] as String?)?.trim();
        final text = (description != null && description.isNotEmpty)
            ? description
            : short;

        return Success(
          ProductDetail(
            code: map['code'] as String? ?? code,
            name: map['name'] as String? ?? '',
            description: text,
            imageUrls: images,
            averageRating: (map['averageRating'] as num?)?.toDouble(),
            priceGross: prices.gross,
            originalPriceGross: prices.originalGross,
            specs: _specsFromJson(map['attributes']),
            defaultVariantCode: _variantCodeFromIri(map['defaultVariant']),
          ),
        );
      },
      failure: (err) async {
        if (err is ApiHttpFailure && err.statusCode == 404) {
          return const Failure(CatalogNotFoundFailure());
        }
        return Failure(_mapFailure(err));
      },
    );
  }

  ProductSummary _summaryFromProductJson(Map<String, dynamic> map) {
    final images = _imageUrls(map['images']);
    final createdRaw = map['createdAt'];
    return ProductSummary(
      code: map['code'] as String? ?? '',
      name: map['name'] as String? ?? '',
      imageUrl: images.isEmpty ? null : images.first,
      averageRating: (map['averageRating'] as num?)?.toDouble(),
      priceGross: (map['price'] as num?)?.toInt(),
      originalPriceGross: (map['originalPrice'] as num?)?.toInt(),
      createdAt: createdRaw is String ? DateTime.tryParse(createdRaw) : null,
    );
  }

  String _productCardsPath({
    required int page,
    required int itemsPerPage,
    String? filter,
  }) {
    return Uri(
      path: '/api/v2/shop/product-cards',
      queryParameters: {
        'itemsPerPage': '$itemsPerPage',
        'page': '$page',
        'filter': ?filter,
      },
    ).toString();
  }

  Future<_VariantPrice> _variantPrice(String variantCode) {
    final cached = _priceCache[variantCode];
    if (cached != null) return Future.value(cached);
    final pending = _priceInflight[variantCode];
    if (pending != null) return pending;

    final future = _readVariantPrice(variantCode);
    _priceInflight[variantCode] = future;
    return future;
  }

  Future<_VariantPrice> _readVariantPrice(String variantCode) async {
    try {
      final loaded = await _loadVariantPrice(variantCode);
      if (loaded.gross != null || loaded.originalGross != null) {
        _priceCache[variantCode] = loaded;
      }
      return loaded;
    } catch (_) {
      return const _VariantPrice();
    } finally {
      _priceInflight.remove(variantCode);
    }
  }

  static String? _variantCodeFromIri(Object? iri) {
    if (iri is! String || iri.isEmpty) return null;
    final code = iri.split('/').last;
    return code.isEmpty ? null : code;
  }

  Future<_VariantPrice> _pricesFor(Object? defaultVariant) {
    final code = _variantCodeFromIri(defaultVariant);
    if (code == null) return Future.value(const _VariantPrice());
    return _variantPrice(code);
  }

  Future<_VariantPrice> _loadVariantPrice(String code) async {
    final result = await _api.get<Map<String, dynamic>>(
      '/api/v2/shop/product-variants/$code',
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );
    return result.when(
      success: (v) => _VariantPrice(
        gross: (v['price'] as num?)?.toInt(),
        originalGross: (v['originalPrice'] as num?)?.toInt(),
      ),
      failure: (_) => const _VariantPrice(),
    );
  }

  List<String> _imageUrls(Object? images) {
    if (images is! List) return const [];
    final urls = <String>[];
    for (final item in images) {
      if (item is Map && item['path'] is String) {
        urls.add(item['path'] as String);
      }
    }
    return urls;
  }

  Map<String, String> _specsFromJson(Object? attributes) {
    if (attributes is! List) return const {};
    final specs = <String, String>{};
    for (final item in attributes) {
      if (item is! Map) continue;
      final name = item['name'] ?? item['code'];
      final value = item['value'] ?? item['localeCode'];
      if (name != null && value != null) {
        specs[name.toString()] = value.toString();
      }
    }
    return specs;
  }

  CatalogFailure _mapFailure(ApiFailure err) {
    return switch (err) {
      ApiNetworkFailure(:final message) => CatalogNetworkFailure(message),
      ApiTimeoutFailure() => const CatalogNetworkFailure('timeout'),
      ApiHttpFailure(:final statusCode, :final body) =>
        CatalogHttpFailure(statusCode: statusCode, message: body),
      ApiParseFailure(:final message) => CatalogUnknownFailure(message),
    };
  }
}

final class _VariantPrice {
  const _VariantPrice({this.gross, this.originalGross});

  final int? gross;
  final int? originalGross;
}
