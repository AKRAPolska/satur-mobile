/// Liip filter used by the shop product box.
/// Cached files are static under public/media/cache.
const syliusProductThumbnailFilter = 'sylius_shop_product_thumbnail';

String syliusThumbnailPath(String path) {
  final separator = path.contains('?') ? '&' : '?';
  return '$path${separator}imageFilter=$syliusProductThumbnailFilter';
}
