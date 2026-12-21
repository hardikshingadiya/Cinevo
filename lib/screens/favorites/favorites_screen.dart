import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/reviews_controller.dart';
import '../../models/movie.dart';
import '../../utils/app_colors.dart';
import '../../widgets/write_review_sheet.dart';
import '../details/movie_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  final VoidCallback? onBrowseMovies;

  const FavoritesScreen({
    super.key,
    this.onBrowseMovies,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<FavoritesController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Obx(() {
          final count = controller.favoriteRecords.length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Favorites',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontFamily: 'Verdana',
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$count saved',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontFamily: 'Verdana',
                ),
              ),
            ],
          );
        }),
        actions: [
          Obx(() {
            final syncing = controller.isSyncing.value;
            return Container(
              margin: const EdgeInsets.only(right: 16),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: syncing
                  ? Padding(
                      padding: const EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : IconButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => controller.syncNow(),
                      icon: Icon(
                        Icons.sync_rounded,
                        color: AppColors.iconSecondary,
                        size: 20,
                      ),
                      tooltip: 'Sync favorites',
                    ),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.favoriteRecords.isEmpty) {
          return Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (controller.favoriteRecords.isEmpty) {
          return _buildEmptyState();
        }

        return RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: () => controller.syncNow(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: controller.favoriteRecords.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final record = controller.favoriteRecords[index];
              final movie = controller.movieForRecord(record);
              return _buildFavoriteCard(
                context,
                controller,
                movie,
                record.movieId,
              );
            },
          ),
        );
      }),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(
                Icons.favorite_border_rounded,
                color: AppColors.primary,
                size: 30,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No favorites yet',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontFamily: 'Verdana',
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Movies you save will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontFamily: 'Verdana',
              ),
            ),
            if (onBrowseMovies != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: onBrowseMovies,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Browse Movies',
                    style: TextStyle(
                      fontFamily: 'Verdana',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFavoriteCard(
    BuildContext context,
    FavoritesController controller,
    MovieItem movie,
    String movieId,
  ) {
    final posterUrl = movie.poster ?? '';
    final hasPoster = posterUrl.isNotEmpty && posterUrl != 'N/A';

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openMovieDetails(context, movieId),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: hasPoster
                  ? Image.network(
                      posterUrl,
                      width: 68,
                      height: 92,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildPosterFallback(),
                    )
                  : _buildPosterFallback(),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 92,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          movie.title ?? movieId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontFamily: 'Verdana',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if ((movie.year ?? '').isNotEmpty) movie.year!,
                            if ((movie.type ?? '').isNotEmpty) movie.type!,
                          ].join(' • '),
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontFamily: 'Verdana',
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                if (Get.isRegistered<ReviewsController>()) {
                                  final reviewsController =
                                      Get.find<ReviewsController>();
                                  showWriteReviewSheet(
                                    context,
                                    movieId: movieId,
                                    movieTitle: movie.title ?? movieId,
                                    existingReview:
                                        reviewsController.myReviewFor(movieId),
                                  );
                                } else {
                                  _openMovieDetails(context, movieId);
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.surfaceLight,
                                foregroundColor: AppColors.textPrimary,
                                side: BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 15,
                                color: AppColors.iconSecondary,
                              ),
                              label: const Text(
                                'Review',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Verdana',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: OutlinedButton(
                            onPressed: () => controller.removeFavorite(movieId),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surfaceLight,
                              side: BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: EdgeInsets.zero,
                            ),
                            child: const Icon(
                              Icons.favorite_rounded,
                              size: 18,
                              color: AppColors.red_notification_favorite,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPosterFallback() {
    return Container(
      width: 68,
      height: 92,
      color: AppColors.surfaceElevated,
      child: Icon(
        Icons.movie_outlined,
        color: AppColors.textMuted,
        size: 26,
      ),
    );
  }

  void _openMovieDetails(BuildContext context, String imdbId) {
    if (imdbId.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MovieDetailsScreen(imdbId: imdbId),
      ),
    );
  }
}
