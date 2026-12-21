import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import '../models/review_record.dart';
import '../repositories/reviews_repository.dart';
import '../services/auth_service.dart';
import '../services/movie_api_service.dart';
import '../services/notification_service.dart';
import 'favorites_controller.dart';

class ReviewsController extends GetxController {
  ReviewsController({
    ReviewsRepository? repository,
    AuthService? authService,
    MovieApiService? movieApiService,
  })  : _repository = repository ?? ReviewsRepository(),
        _authService = authService ?? AuthService(),
        _movieApiService = movieApiService ?? MovieApiService();

  final ReviewsRepository _repository;
  final AuthService _authService;
  final MovieApiService _movieApiService;

  final RxMap<String, List<ReviewRecord>> reviewsByMovie =
      <String, List<ReviewRecord>>{}.obs;
  final RxList<ReviewRecord> myReviews = <ReviewRecord>[].obs;
  final RxMap<String, String> movieTitles = <String, String>{}.obs;
  final RxMap<String, bool> loadingByMovie = <String, bool>{}.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  StreamSubscription<User?>? _authSubscription;

  String? get currentUserId => _authService.currentUser?.uid;

  String get currentDisplayName =>
      (_authService.currentUser?.displayName ?? '').trim();

  bool get hasDisplayName => currentDisplayName.isNotEmpty;

  Future<void> init() async {
    await _repository.init();
    await _authService.syncUsernameFromFirestore();
    await syncMyReviews();

    _authSubscription?.cancel();
    _authSubscription = _authService.authStateChanges.listen((user) async {
      if (user != null) {
        await _authService.syncUsernameFromFirestore();
        await syncMyReviews(user.uid);
        for (final movieId in reviewsByMovie.keys.toList()) {
          await loadMovieReviews(movieId);
        }
      } else {
        myReviews.clear();
      }
    });
  }

  Future<void> syncMyReviews([String? overrideUid]) async {
    // 1. Show local SQLite reviews for this user immediately.
    await loadMyReviews();
    final uid = overrideUid ?? currentUserId;
    if (uid == null || uid.isEmpty) return;

    // 2. Sync pending changes and pull any cloud reviews for this user.
    try {
      final synced = await _repository.syncUserReviewsFromCloud(uid);
      myReviews.assignAll(synced);
      _hydrateMovieTitles(synced.map((r) => r.movieId));
    } catch (_) {
      // Keep local reviews visible if offline or Firestore rules block read.
    }
  }

  Future<void> loadMyReviews() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      myReviews.clear();
      return;
    }
    try {
      final list = await _repository.getLocalReviewsByUser(uid);
      myReviews.assignAll(list);
      _hydrateMovieTitles(list.map((r) => r.movieId));
    } catch (_) {
      // Keep existing list on local read error.
    }
  }

  String movieTitleFor(String movieId) {
    final cached = movieTitles[movieId];
    if (cached != null && cached.isNotEmpty) return cached;

    if (Get.isRegistered<FavoritesController>()) {
      final favTitle =
          Get.find<FavoritesController>().hydratedMovies[movieId]?.title;
      if (favTitle != null && favTitle.isNotEmpty) {
        movieTitles[movieId] = favTitle;
        return favTitle;
      }
    }
    return movieId;
  }

  Future<void> _hydrateMovieTitles(Iterable<String> movieIds) async {
    for (final movieId in movieIds) {
      if (movieTitles.containsKey(movieId)) continue;

      if (Get.isRegistered<FavoritesController>()) {
        final favTitle =
            Get.find<FavoritesController>().hydratedMovies[movieId]?.title;
        if (favTitle != null && favTitle.isNotEmpty) {
          movieTitles[movieId] = favTitle;
          continue;
        }
      }

      try {
        final details = await _movieApiService.getMovieDetails(movieId);
        final title = details.title?.trim();
        if (title != null && title.isNotEmpty) {
          movieTitles[movieId] = title;
        }
      } catch (_) {
        // Offline or API error: keep existing fallback.
      }
    }
  }

  List<ReviewRecord> reviewsFor(String movieId) {
    return reviewsByMovie[movieId] ?? const <ReviewRecord>[];
  }

  ReviewRecord? myReviewFor(String movieId) {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return null;
    for (final review in reviewsFor(movieId)) {
      if (review.userId == uid) return review;
    }
    return null;
  }

  Future<void> loadMovieReviews(String movieId) async {
    loadingByMovie[movieId] = true;
    errorMessage.value = null;

    // 1. Show local cached reviews immediately.
    try {
      final local = await _repository.getLocalReviews(movieId);
      reviewsByMovie[movieId] = local;
    } catch (_) {
      // Non-fatal; continue to remote fetch.
    }

    // 2. Sync pending + fetch latest community reviews from Firestore.
    try {
      final merged = await _repository.fetchAndMergeReviews(
        movieId,
        currentUserId: currentUserId,
      );
      reviewsByMovie[movieId] = merged;
      await loadMyReviews();
    } catch (_) {
      if (reviewsFor(movieId).isEmpty) {
        errorMessage.value = 'Offline: unable to fetch community reviews.';
      }
    } finally {
      loadingByMovie[movieId] = false;
    }
  }

  Future<bool> submitReview({
    required String movieId,
    required ReviewVerdict verdict,
    required String comment,
    String? username,
    String? movieTitle,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      errorMessage.value = 'Please sign in to post a review.';
      return false;
    }

    if (movieTitle != null && movieTitle.trim().isNotEmpty) {
      movieTitles[movieId] = movieTitle.trim();
    }

    isSubmitting.value = true;
    errorMessage.value = null;

    try {
      final cleanOverride = username?.trim();
      if (cleanOverride != null && cleanOverride.isNotEmpty) {
        await _authService.updateUsername(cleanOverride);
      }

      final authorName = (cleanOverride != null && cleanOverride.isNotEmpty)
          ? cleanOverride
          : _resolveAuthorName(user);
      await _repository.saveReview(
        movieId: movieId,
        userId: user.uid,
        authorName: authorName,
        verdict: verdict,
        comment: comment,
      );
      final updated = await _repository.getLocalReviews(movieId);
      reviewsByMovie[movieId] = updated;
      await loadMyReviews();
      NotificationService.instance.cancelMovieNudge(movieId);
      return true;
    } catch (_) {
      errorMessage.value = 'Unable to save review.';
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> deleteMyReview(String movieId) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return;

    isSubmitting.value = true;
    try {
      await _repository.deleteReview(movieId: movieId, userId: uid);
      final updated = await _repository.getLocalReviews(movieId);
      reviewsByMovie[movieId] = updated;
      await loadMyReviews();
    } finally {
      isSubmitting.value = false;
    }
  }

  String _resolveAuthorName(User user) {
    final display = user.displayName?.trim();
    if (display != null && display.isNotEmpty) return display;
    return 'Cinevo User';
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    super.onClose();
  }
}
