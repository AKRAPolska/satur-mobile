import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:satur_app/core/theme/satur_colors.dart';
import 'package:satur_app/features/catalog/domain/product_summary.dart';
import 'package:satur_app/features/catalog/presentation/home/home_cubit.dart';
import 'package:satur_app/features/catalog/presentation/home/home_state.dart';
import 'package:satur_app/features/catalog/presentation/home/widgets/home_product_rail.dart';
import 'package:satur_app/features/catalog/presentation/product_list/widgets/catalog_top_bar.dart';
import 'package:satur_app/features/catalog/presentation/shared/catalog_bottom_nav.dart';
import 'package:satur_app/features/catalog/presentation/shared/catalog_nav.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<HomeCubit>().load();
  }

  void _openProduct(ProductSummary product) {
    context.push('/products/${product.code}');
  }

  void _openOffer() => context.go('/products');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaturColors.surface,
      body: Column(
        children: [
          const CatalogTopBar(),
          Expanded(
            child: BlocBuilder<HomeCubit, HomeState>(
              builder: (context, state) {
                return switch (state) {
                  HomeInitial() || HomeLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                  HomeFailureState() => const _HomeError(),
                  HomeLoaded(:final newest, :final recommended) =>
                    _HomeBody(
                      newest: newest,
                      recommended: recommended,
                      onProduct: _openProduct,
                      onSeeAll: _openOffer,
                    ),
                };
              },
            ),
          ),
          CatalogBottomNav(
            active: CatalogTab.start,
            onTap: (tab) => handleCatalogTabNavigation(context, tab),
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.newest,
    required this.recommended,
    required this.onProduct,
    required this.onSeeAll,
  });

  final List<ProductSummary> newest;
  final List<ProductSummary> recommended;
  final ValueChanged<ProductSummary> onProduct;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    if (newest.isEmpty && recommended.isEmpty) {
      return const Center(child: Text('Brak produktów'));
    }

    return ListView(
      children: [
        HomeProductRail(
          title: 'Nowości',
          products: newest,
          onSeeAll: onSeeAll,
          onProduct: onProduct,
        ),
        HomeProductRail(
          title: 'Polecane dla Ciebie',
          products: recommended,
          onSeeAll: onSeeAll,
          onProduct: onProduct,
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _HomeError extends StatelessWidget {
  const _HomeError();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Nie udało się wczytać strony głównej'),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.read<HomeCubit>().load(),
            child: const Text('Spróbuj ponownie'),
          ),
        ],
      ),
    );
  }
}
