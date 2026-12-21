import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import '../models/favorite_record.dart';
import '../models/movie.dart';
import '../repositories/favorites_repository.dart';
import '../services/auth_service.dart';
import '../services/movie_api_service.dart';
import '../services/notification_service.dart';
import 'reviews_controller.dart';

class FavoritesController extends GetxController {
  FavoritesController({
    FavoritesRepository? repository,
    AuthService? authService,
    MovieApiService? movieApiService,
  })  : _repository = repository ?? FavoritesRepository(),
        _authService = authService ?? AuthService(),
        _movieApiService = movieApiService ?? MovieApiService();

  final FavoritesRepository _repository;
  final AuthService _authService;
  final MovieApiService _movieApiService;

  final RxList<FavoriteRecord> favoriteRecords = <FavoriteRecord>[].obs;
  final RxMap<String, MovieItem> hydratedMovies = <String, MovieItem>{}.obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;
  final RxnString errorMessage = RxnString();

  StreamSubscription<User?>? _authSubscription;

  Future<void> init() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      await _repository.init();
      await _reloadLocal();
    } catch (_) {
      errorMessage.value = 'Unable to open local favorites.';
    } finally {
      isLoading.value = false;
    }

    // Sync immediately if already signed in, and whenever auth state changes.
    _authSubscription?.cancel();
    _authSubscription = _authService.authStateChanges.listen((user) {
      if (user != null) {
        syncNow(user.uid);
      }
    });
  }

  bool isFavorite(String movieId) {
    return favoriteRecords.any((record) => record.movieId == movieId);
  }

  MovieItem movieForRecord(FavoriteRecord record) {
    return hydratedMovies[record.movieId] ??
        MovieItem(
          imdbID: record.movieId,
          title: record.movieId,
        );
  }

  Future<void> toggleFavorite(
    String movieId, {
    MovieItem? moviePreview,
  }) async {
    if (moviePreview != null) {
      hydratedMovies[movieId] = moviePreview;
    }

    if (isFavorite(movieId)) {
      await removeFavorite(movieId);
    } else {
      await addFavorite(movieId);
    }
  }

  Future<void> addFavorite(String movieId) async {
    errorMessage.value = null;
    final uid = _authService.currentUser?.uid;
    await _repository.addFavorite(movieId, uid: uid);
    await _reloadLocal();

    final title = hydratedMovies[movieId]?.title ?? 'this movie';
    final alreadyReviewed = Get.isRegistered<ReviewsController>() &&
        Get.find<ReviewsController>().myReviewFor(movieId) != null;

    NotificationService.instance.scheduleUnreviewedFavoriteNudge(
      movieId: movieId,
      movieTitle: title,
      alreadyReviewed: alreadyReviewed,
    );
    NotificationService.instance.syncWeekendWatchlistReminder(
      favoriteRecords.length,
    );
  }

  Future<void> removeFavorite(String movieId) async {
    errorMessage.value = null;
    final uid = _authService.currentUser?.uid;
    await _repository.removeFavorite(movieId, uid: uid);
    await _reloadLocal();

    NotificationService.instance.cancelMovieNudge(movieId);
    NotificationService.instance.syncWeekendWatchlistReminder(
      favoriteRecords.length,
    );
  }

  Future<void> syncNow([String? overrideUid]) async {
    final uid = overrideUid ?? _authService.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    isSyncing.value = true;
    errorMessage.value = null;

    try {
      final synced = await _repository.syncWithCloud(uid);
      favoriteRecords.assignAll(synced);
      NotificationService.instance.syncWeekendWatchlistReminder(
        favoriteRecords.length,
      );
      await _hydrateMissingMovies();
    } catch (_) {
      // Keep local favourites visible; pending actions will retry later.
      errorMessage.value = 'Offline: showing saved local favorites.';
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> _reloadLocal() async {
    final local = await _repository.getLocalFavorites();
    favoriteRecords.assignAll(local);
    await _hydrateMissingMovies();
  }

  Future<void> _hydrateMissingMovies() async {
    final missingIds = favoriteRecords
        .map((r) => r.movieId)
        .where((id) => !hydratedMovies.containsKey(id))
        .toList();

    for (final imdbId in missingIds) {
      try {
        final details = await _movieApiService.getMovieDetails(imdbId);
        hydratedMovies[imdbId] = MovieItem(
          imdbID: details.imdbID ?? imdbId,
          title: details.title,
          year: details.year,
          poster: details.poster,
        );
      } catch (_) {
        // Offline or API error: keep fallback MovieItem with imdbId.
      }
    }
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    super.onClose();
  }
}
