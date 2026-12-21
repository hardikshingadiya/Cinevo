import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/reviews_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../models/review_record.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../details/movie_details_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  bool _isSigningOut = false;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<ReviewsController>()) {
      Get.find<ReviewsController>().syncMyReviews();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final email = user?.email ?? 'No email available';
    final displayName = (user?.displayName ?? '').trim();
    final initial = (displayName.isNotEmpty
            ? displayName[0]
            : (email.isNotEmpty ? email[0] : 'C'))
        .toUpperCase();

    final favoritesController = Get.isRegistered<FavoritesController>()
        ? Get.find<FavoritesController>()
        : null;
    final reviewsController = Get.isRegistered<ReviewsController>()
        ? Get.find<ReviewsController>()
        : null;
    final themeController = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Profile',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontFamily: 'Verdana',
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton.icon(
              onPressed: _isSigningOut ? null : _handleSignOut,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.surfaceLight,
                foregroundColor: AppColors.error,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: AppColors.error.withValues(alpha: 0.4),
                  ),
                ),
              ),
              icon: _isSigningOut
                  ? SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.error,
                      ),
                    )
                  : const Icon(Icons.logout_rounded, size: 17),
              label: Text(
                _isSigningOut ? 'Signing Out' : 'Sign Out',
                style: const TextStyle(
                  fontFamily: 'Verdana',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Minimalist Account Header
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border, width: 1.2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName.isNotEmpty
                            ? displayName
                            : 'Set your username',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Typographic Stats Strip
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                border: Border.symmetric(
                  horizontal: BorderSide(color: AppColors.border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Obx(() {
                      final favCount =
                          favoritesController?.favoriteRecords.length ?? 0;
                      return _buildStatItem(
                        label: 'Favorites',
                        count: favCount,
                      );
                    }),
                  ),
                  Container(
                    width: 1,
                    height: 30,
                    color: AppColors.border,
                  ),
                  Expanded(
                    child: Obx(() {
                      final reviewCount =
                          reviewsController?.myReviews.length ?? 0;
                      return _buildStatItem(
                        label: 'My Reviews',
                        count: reviewCount,
                      );
                    }),
                  ),
                ],
              ),
            ),

            if (themeController != null) ...[
              const SizedBox(height: 22),
              Text(
                'Theme',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 10),
              Obx(() {
                final activeMode = themeController.mode.value;
                return Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _buildThemeOption(
                        controller: themeController,
                        mode: AppThemeMode.dark,
                        swatchBg: const Color(0xFF0D0D0F),
                        swatchAccent: const Color(0xFFE5A00D),
                        isSelected: activeMode == AppThemeMode.dark,
                      ),
                      _buildThemeOption(
                        controller: themeController,
                        mode: AppThemeMode.light,
                        swatchBg: const Color(0xFFFAF8F5),
                        swatchAccent: const Color(0xFFC97A00),
                        isSelected: activeMode == AppThemeMode.light,
                      ),
                      _buildThemeOption(
                        controller: themeController,
                        mode: AppThemeMode.cool,
                        swatchBg: const Color(0xFFF4F8FB),
                        swatchAccent: const Color(0xFF0284C7),
                        isSelected: activeMode == AppThemeMode.cool,
                      ),
                    ],
                  ),
                );
              }),
            ],

            const SizedBox(height: 24),

            Text(
              'My Reviews',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 8),

            if (reviewsController == null)
              _buildEmptyReviewsCard()
            else
              Obx(() {
                final reviews = reviewsController.myReviews;
                if (reviews.isEmpty) {
                  return _buildEmptyReviewsCard();
                }
                return Column(
                  children: [
                    for (int i = 0; i < reviews.length; i++) ...[
                      if (i > 0)
                        Divider(color: AppColors.border, height: 1),
                      _buildReviewRow(
                        context,
                        reviews[i],
                        reviewsController.movieTitleFor(reviews[i].movieId),
                      ),
                    ],
                  ],
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption({
    required ThemeController controller,
    required AppThemeMode mode,
    required Color swatchBg,
    required Color swatchAccent,
    required bool isSelected,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.setTheme(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: isSelected
                ? Border.all(color: AppColors.primary.withValues(alpha: 0.6))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: swatchBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: swatchAccent, width: 2.5),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                mode.label,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required int count,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyReviewsCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        "You haven't written any reviews yet.",
        style: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildReviewRow(
    BuildContext context,
    ReviewRecord review,
    String movieTitle,
  ) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MovieDetailsScreen(imdbId: review.movieId),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    movieTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (review.syncStatus != ReviewSyncStatus.synced)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      'Pending',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: review.verdict.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      review.verdict.label,
                      style: TextStyle(
                        color: review.verdict.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              review.comment,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSignOut() async {
    setState(() => _isSigningOut = true);
    try {
      await _authService.signOut();
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }
}
