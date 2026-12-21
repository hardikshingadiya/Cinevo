
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/reviews_controller.dart';
import '../../models/movie.dart';
import '../../models/movie_details.dart';
import '../../models/review_record.dart';
import '../../services/movie_api_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/write_review_sheet.dart';

class MovieDetailsScreen extends StatefulWidget {
  final String imdbId;

  const MovieDetailsScreen({
    super.key,
    required this.imdbId,
  });

  @override
  State<MovieDetailsScreen> createState() =>
      _MovieDetailsScreenState();
}

class _MovieDetailsScreenState
    extends State<MovieDetailsScreen> {
  final MovieApiService _movieApiService = MovieApiService();

  MovieDetails? movieDetails;
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchMovieDetails();
    if (Get.isRegistered<ReviewsController>()) {
      Get.find<ReviewsController>().loadMovieReviews(widget.imdbId);
    }
  }

  Future<void> fetchMovieDetails() async {
    try {
      final result =
      await _movieApiService.getMovieDetails(widget.imdbId);

      if (!mounted) return;

      setState(() {
        movieDetails = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load movie details.';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text(
          'Movie Details',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          if (Get.isRegistered<FavoritesController>())
            Obx(() {
              final favController = Get.find<FavoritesController>();
              final isFav = favController.isFavorite(widget.imdbId);
              return IconButton(
                onPressed: () {
                  final details = movieDetails;
                  favController.toggleFavorite(
                    widget.imdbId,
                    moviePreview: details == null
                        ? null
                        : MovieItem(
                            imdbID: details.imdbID ?? widget.imdbId,
                            title: details.title,
                            year: details.year,
                            poster: details.poster,
                          ),
                  );
                },
                icon: Icon(
                  isFav
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFav
                      ? AppColors.red_notification_favorite
                      : AppColors.iconPrimary,
                ),
                tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
              );
            }),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    isLoading = true;
                    errorMessage = null;
                  });
                  fetchMovieDetails();
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    final movie = movieDetails;

    if (movie == null) {
      return const SizedBox.shrink();
    }

    final bottomPadding = MediaQuery.paddingOf(context).bottom + 32;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMovieHeader(movie),
            _buildVerdictStats(),
            _buildMovieOverview(movie),
            _buildCommunityReviews(movie),
            _buildMovieCredits(movie),
            SizedBox(height: bottomPadding),
          ],
        ),
      ),
    );
  }

  // Cinematic backdrop with a complete portrait poster.
  Widget _buildMovieHeader(MovieDetails movie) {
    final posterUrl = movie.poster ?? '';
    final hasPoster =
        posterUrl.isNotEmpty && posterUrl != 'N/A';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 390,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Blurred background fills the landscape area.
              if (hasPoster)
                Image.network(
                  posterUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                  const SizedBox.shrink(),
                ),

              if (hasPoster)
                ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: 22,
                      sigmaY: 22,
                    ),
                    child: Container(
                      color: AppColors.background.withValues(
                        alpha: 0.48,
                      ),
                    ),
                  ),
                ),

              // Dark fallback if no poster is available.
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.background.withValues(alpha: 0.1),
                      AppColors.background.withValues(alpha: 0.25),
                      AppColors.background,
                    ],
                  ),
                ),
              ),

              // Original poster remains fully visible.
              if (hasPoster)
                Positioned(
                  top: 12,
                  bottom: 48,
                  left: 0,
                  right: 0,
                  child: Image.network(
                    posterUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        _buildPosterPlaceholder(),
                  ),
                )
              else
                Positioned(
                  top: 24,
                  bottom: 48,
                  left: 0,
                  right: 0,
                  child: _buildPosterPlaceholder(),
                ),

              // Bottom gradient makes the title readable.
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.background.withValues(alpha: 0.15),
                      AppColors.background,
                    ],
                    stops: const [0.35, 0.72, 1],
                  ),
                ),
              ),

              Positioned(
                left: 20,
                right: 20,
                bottom: 18,
                child: Text(
                  movie.title ?? 'Unknown Movie',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Rating and movie metadata.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 10,
            children: [
              _buildRating(movie.imdbRating),
              _buildMetadata(
                Icons.calendar_month_rounded,
                movie.year ?? 'Year N/A',
              ),
              _buildMetadata(
                Icons.schedule_rounded,
                movie.runtime ?? 'Runtime N/A',
              ),
              if (movie.rated != null &&
                  movie.rated!.isNotEmpty &&
                  movie.rated != 'N/A')
                _buildMetadata(
                  Icons.local_movies_outlined,
                  movie.rated!,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPosterPlaceholder() {
    return Center(
      child: Container(
        width: 180,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.movie_outlined,
          size: 64,
          color: AppColors.textMuted,
        ),
      ),
    );
  }

  Widget _buildRating(String? rating) {
    final hasRating =
        rating != null && rating.isNotEmpty && rating != 'N/A';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.star_rounded,
          color: Color(0xFFFFC400),
          size: 21,
        ),
        const SizedBox(width: 5),
        Text(
          hasRating ? rating : 'N/A',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          'IMDb',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildMetadata(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 15,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildVerdictStats() {
    if (!Get.isRegistered<ReviewsController>()) {
      return const SizedBox.shrink();
    }

    final controller = Get.find<ReviewsController>();

    return Obx(() {
      final reviews = controller.reviewsFor(widget.imdbId);
      if (reviews.isEmpty) {
        return const SizedBox.shrink();
      }

      final total = reviews.length;
      final counts = <ReviewVerdict, int>{
        for (final v in ReviewVerdict.values) v: 0,
      };
      for (final review in reviews) {
        counts[review.verdict] = (counts[review.verdict] ?? 0) + 1;
      }

      final activeVerdicts = ReviewVerdict.values
          .where((v) => (counts[v] ?? 0) > 0)
          .toList();

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.surfaceLight,
                AppColors.surface,
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.38),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Audience Verdict',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '$total ${total == 1 ? 'review' : 'reviews'}',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3D Multi-Color Segmented Rating Bar
              Container(
                height: 16,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppColors.backgroundDark,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: [
                      for (int i = 0; i < activeVerdicts.length; i++) ...[
                        if (i > 0)
                          Container(
                            width: 2,
                            color: AppColors.backgroundDark,
                          ),
                        Expanded(
                          flex: counts[activeVerdicts[i]]!,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color.lerp(
                                    activeVerdicts[i].color,
                                    Colors.white,
                                    0.28,
                                  )!,
                                  activeVerdicts[i].color,
                                  Color.lerp(
                                    activeVerdicts[i].color,
                                    Colors.black,
                                    0.28,
                                  )!,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: activeVerdicts[i]
                                      .color
                                      .withValues(alpha: 0.35),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Color Dot + Verdict + Percentage Legend (Single-line horizontal scroll)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (int i = 0; i < activeVerdicts.length; i++) ...[
                      if (i > 0) const SizedBox(width: 16),
                      Builder(
                        builder: (_) {
                          final verdict = activeVerdicts[i];
                          final count = counts[verdict]!;
                          final percent = ((count / total) * 100).round();
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: verdict.color,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          verdict.color.withValues(alpha: 0.55),
                                      blurRadius: 5,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${verdict.label} ',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '$percent%',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildMovieOverview(MovieDetails movie) {
    final genres = (movie.genre ?? '')
        .split(',')
        .map((genre) => genre.trim())
        .where(
          (genre) => genre.isNotEmpty && genre != 'N/A',
    )
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Genre chips.
          if (genres.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: genres.map((genre) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.primaryDark.withValues(
                        alpha: 0.65,
                      ),
                    ),
                  ),
                  child: Text(
                    genre,
                    style: TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 26),

          Text(
            'Overview',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            movie.plot != null &&
                movie.plot!.isNotEmpty &&
                movie.plot != 'N/A'
                ? movie.plot!
                : 'No plot is available for this movie.',
            textAlign: TextAlign.justify,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.7,
            ),
          ),

          const SizedBox(height: 26),

          // Stand-out Write a Review button matching Cinevo's purple accent UI.
          if (Get.isRegistered<ReviewsController>())
            Obx(() {
              final reviewsController = Get.find<ReviewsController>();
              final existing = reviewsController.myReviewFor(widget.imdbId);
              return Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary,
                      AppColors.primaryLight,
                      AppColors.primaryDark,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.65),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => showWriteReviewSheet(
                      context,
                      movieId: widget.imdbId,
                      movieTitle: movie.title ?? 'Movie',
                      existingReview: existing,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.onPrimary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.rate_review_rounded,
                              color: AppColors.onPrimary,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              existing != null
                                  ? 'Edit Your Review'
                                  : 'Write a Review',
                              style: TextStyle(
                                color: AppColors.onPrimary,
                                fontFamily: 'Verdana',
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.onPrimary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildCommunityReviews(MovieDetails movie) {
    if (!Get.isRegistered<ReviewsController>()) {
      return const SizedBox.shrink();
    }

    final controller = Get.find<ReviewsController>();

    return Obx(() {
      final reviews = controller.reviewsFor(widget.imdbId);
      final isFetching = controller.loadingByMovie[widget.imdbId] ?? false;

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Community Reviews (${reviews.length})',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isFetching)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (reviews.isEmpty && !isFetching)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'No reviews yet. Be the first to share your verdict.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontFamily: 'Verdana',
                    fontSize: 13,
                  ),
                ),
              )
            else
              Column(
                children: reviews.map((review) {
                  final isMine = review.userId == controller.currentUserId;
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isMine
                            ? AppColors.primary.withValues(alpha: 0.45)
                            : AppColors.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isMine
                                    ? '${review.authorName} (You)'
                                    : review.authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontFamily: 'Verdana',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (review.syncStatus != ReviewSyncStatus.synced)
                              Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Pending sync',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 10,
                                    fontFamily: 'Verdana',
                                  ),
                                ),
                              ),
                            _buildVerdictBadge(review.verdict),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          review.comment,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontFamily: 'Verdana',
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildVerdictBadge(ReviewVerdict verdict) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: verdict.color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: verdict.color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(verdict.icon, size: 13, color: verdict.color),
          const SizedBox(width: 5),
          Text(
            verdict.label,
            style: TextStyle(
              color: verdict.color,
              fontFamily: 'Verdana',
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMovieCredits(MovieDetails movie) {
    final credits = [
      ('Director', movie.director),
      ('Writer', movie.writer),
      ('Cast', movie.actors),
      ('Language', movie.language),
      ('IMDb Votes', movie.imdbVotes),
    ];

    final availableCredits = credits.where((item) {
      final value = item.$2;
      return value != null &&
          value.isNotEmpty &&
          value != 'N/A';
    }).toList();

    if (availableCredits.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Movie Information',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.border,
              ),
            ),
            child: Column(
              children: [
                for (int i = 0; i < availableCredits.length; i++) ...[
                  if (i > 0)
                    Divider(
                      color: AppColors.border,
                      height: 24,
                    ),
                  _buildCreditRow(
                    availableCredits[i].$1,
                    availableCredits[i].$2!,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreditRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}