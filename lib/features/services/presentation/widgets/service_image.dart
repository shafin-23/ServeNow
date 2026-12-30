import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Displays a service photo from either a bundled local asset (`assets/...`)
/// or a remote URL (`https://...`), with a clean theme-matched fallback.
class ServiceImage extends StatelessWidget {
  const ServiceImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholderIconSize = 36,
  });

  final String? imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final double placeholderIconSize;

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim();

    if (trimmed == null || trimmed.isEmpty) {
      return _buildPlaceholder(context);
    }

    if (trimmed.startsWith('assets/')) {
      return Image.asset(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _buildPlaceholder(context),
      );
    }

    return CachedNetworkImage(
      imageUrl: trimmed,
      width: width,
      height: height,
      fit: fit,
      placeholder: (_, _) => _buildPlaceholder(context, isLoading: true),
      errorWidget: (_, _, _) => _buildPlaceholder(context),
    );
  }

  Widget _buildPlaceholder(BuildContext context, {bool isLoading = false}) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: width,
      height: height,
      color: colorScheme.primary.withValues(alpha: 0.10),
      child: Center(
        child: isLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorScheme.primary,
                ),
              )
            : Icon(
                Icons.home_repair_service_rounded,
                size: placeholderIconSize,
                color: colorScheme.primary,
              ),
      ),
    );
  }
}
