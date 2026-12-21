import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/favorites_controller.dart';
import '../../models/movie.dart';
import '../../services/gemini_search_service.dart';
import '../../services/movie_api_service.dart';
import '../../utils/app_colors.dart';
import '../details/movie_details_screen.dart';

class SmartSearchScreen extends StatefulWidget {
  const SmartSearchScreen({super.key});

  @override
  State<SmartSearchScreen> createState() => _SmartSearchScreenState();
}

class _SmartSearchScreenState extends State<SmartSearchScreen> {
  final TextEditingController _promptController = TextEditingController();
  final GeminiSearchService _geminiService = GeminiSearchService();
  final MovieApiService _movieApiService = MovieApiService();

  static const Map<String, List<String>> _genreImdbIds = {
    'Sci-Fi': [
      'tt1375666', // Inception
      'tt0816692', // Interstellar
      'tt15239678', // Dune: Part Two
      'tt0133093', // The Matrix
      'tt1856101', // Blade Runner 2049
      'tt2543164', // Arrival
      'tt3659388', // The Martian
      'tt0470752', // Ex Machina
    ],
    'Action': [
      'tt0468569', // The Dark Knight
      'tt1392190', // Mad Max: Fury Road
      'tt10366206', // John Wick: Chapter 4
      'tt1745960', // Top Gun: Maverick
      'tt0172495', // Gladiator
      'tt4912910', // Mission: Impossible - Fallout
      'tt2911666', // John Wick
      'tt4154796', // Avengers: Endgame
    ],
    'Thriller': [
      'tt6751668', // Parasite
      'tt0114369', // Se7en
      'tt1130884', // Shutter Island
      'tt2267998', // Gone Girl
      'tt1392214', // Prisoners
      'tt8946378', // Knives Out
      'tt0102926', // The Silence of the Lambs
      'tt0407887', // The Departed
    ],
    'Comedy': [
      'tt1517268', // Barbie
      'tt2278388', // The Grand Budapest Hotel
      'tt1119646', // The Hangover
      'tt0829482', // Superbad
      'tt9484998', // Palm Springs
      'tt1431045', // Deadpool
      'tt0107048', // Groundhog Day
      'tt2704998', // Game Night
    ],
    'Horror': [
      'tt5052448', // Get Out
      'tt7784604', // Hereditary
      'tt1457767', // The Conjuring
      'tt6644200', // A Quiet Place
      'tt0081505', // The Shining
      'tt1396484', // It
      'tt2321549', // The Babadook
      'tt3235888', // It Follows
    ],
    'Drama': [
      'tt0111161', // The Shawshank Redemption
      'tt15398776', // Oppenheimer
      'tt2582802', // Whiplash
      'tt0137523', // Fight Club
      'tt0109830', // Forrest Gump
      'tt7286456', // Joker
      'tt0068646', // The Godfather
      'tt0993846', // The Wolf of Wall Street
    ],
    'Romance': [
      'tt3783958', // La La Land
      'tt0338013', // Eternal Sunshine of the Spotless Mind
      'tt0332280', // The Notebook
      'tt1798709', // Her
      'tt13238346', // Past Lives
      'tt0112471', // Before Sunrise
      'tt1022603', // 500 Days of Summer
      'tt0414387', // Pride & Prejudice
    ],
    'Animation': [
      'tt9362722', // Spider-Man: Across the Spider-Verse
      'tt0245429', // Spirited Away
      'tt2380307', // Coco
      'tt2096673', // Inside Out
      'tt0910970', // WALL-E
      'tt5311514', // Your Name
      'tt4633694', // Spider-Man: Into the Spider-Verse
      'tt0317219', // Cars
    ],
  };

  String? _selectedGenre;
  bool _isLoading = false;
  String? _errorMessage;
  List<String> _appliedFilters = [];
  List<MovieItem> _results = [];

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 24;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: Text(
          'Smart Search',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Browse by Genre
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Browse by Genre',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_selectedGenre != null || _results.isNotEmpty)
                    TextButton(
                      onPressed: _isLoading ? null : _clearResults,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Clear',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _genreImdbIds.keys.map((genre) {
                  final isSelected = _selectedGenre == genre;
                  return GestureDetector(
                    onTap: _isLoading ? null : () => _onGenreSelected(genre),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryLight
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        genre,
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.onPrimary
                              : AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              // Divider: ---- OR ----
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        'OR',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
              ),

              // 2. AI Mood / Storyline Search
              Text(
                'Ask AI by Mood or Storyline',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Share how you feel, a plot hint, or a movie you loved.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _promptController,
                enabled: !_isLoading,
                maxLines: 3,
                maxLength: 240,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _onAiSearch(),
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surfaceElevated,
                  counterText: '',
                  hintText:
                      'e.g. "A mind-bending space movie with emotional depth" or "Movies like Inception"',
                  hintStyle: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                  contentPadding: const EdgeInsets.all(14),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.border),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _onAiSearch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.55),
                    foregroundColor: AppColors.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isLoading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 19),
                  label: Text(
                    _isLoading ? 'Finding Movies...' : 'Find Movies',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              // Error Banner
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],

              // Applied AI Filters
              if (_appliedFilters.isNotEmpty) ...[
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _appliedFilters.map((tag) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          color: AppColors.primaryLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],

              // Results Grid
              if (_results.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedGenre != null
                          ? '$_selectedGenre Movies'
                          : 'Recommended for You',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: _isLoading ? null : _clearResults,
                      child: Text(
                        'Clear',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _results.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.62,
                  ),
                  itemBuilder: (context, index) {
                    return _buildMovieCard(_results[index]);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMovieCard(MovieItem movie) {
    final posterUrl = movie.poster ?? '';
    final hasPoster = posterUrl.isNotEmpty && posterUrl != 'N/A';

    return GestureDetector(
      onTap: () {
        final imdbId = movie.imdbID;
        if (imdbId == null || imdbId.isEmpty) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MovieDetailsScreen(imdbId: imdbId),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: hasPoster
                      ? Image.network(
                          posterUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildPosterFallback(),
                        )
                      : _buildPosterFallback(),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: _buildFavoriteButton(movie),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            movie.title ?? 'Unknown Movie',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            movie.year ?? '',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPosterFallback() {
    return Container(
      color: AppColors.surface,
      child: Icon(
        Icons.movie_outlined,
        color: AppColors.textSecondary,
        size: 38,
      ),
    );
  }

  Widget _buildFavoriteButton(MovieItem movie) {
    final imdbId = movie.imdbID;
    if (imdbId == null ||
        imdbId.isEmpty ||
        !Get.isRegistered<FavoritesController>()) {
      return const SizedBox.shrink();
    }

    final favController = Get.find<FavoritesController>();
    return Obx(() {
      final isFav = favController.isFavorite(imdbId);
      return GestureDetector(
        onTap: () => favController.toggleFavorite(imdbId, moviePreview: movie),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.backgroundDark.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isFav
                  ? AppColors.red_notification_favorite.withValues(alpha: 0.6)
                  : AppColors.border,
            ),
          ),
          child: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFav
                ? AppColors.red_notification_favorite
                : AppColors.iconPrimary,
            size: 18,
          ),
        ),
      );
    });
  }

  void _clearResults() {
    setState(() {
      _selectedGenre = null;
      _appliedFilters = [];
      _results = [];
      _errorMessage = null;
    });
  }

  Future<void> _onGenreSelected(String genre) async {
    if (_selectedGenre == genre) {
      _clearResults();
      return;
    }

    final ids = _genreImdbIds[genre];
    if (ids == null || ids.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _selectedGenre = genre;
      _appliedFilters = [];
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _movieApiService.fetchMoviesByIds(ids);
      if (!mounted) return;
      setState(() {
        _results = data.movies;
        _isLoading = false;
        if (_results.isEmpty) {
          _errorMessage = 'No movies found for $genre right now.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load $genre movies. Check your connection.';
      });
    }
  }

  Future<void> _onAiSearch() async {
    FocusScope.of(context).unfocus();
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      setState(() => _errorMessage = 'Please describe what you want to watch.');
      return;
    }

    setState(() {
      _selectedGenre = null;
      _appliedFilters = [];
      _results = [];
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final aiResult = await _geminiService.discoverMovies(prompt);
      final hydrated = await Future.wait(
        aiResult.recommendations.map(
          (rec) => _movieApiService.getMovieByTitle(rec.title, year: rec.year),
        ),
      );

      final movies = <MovieItem>[];
      final seenIds = <String>{};
      for (final item in hydrated) {
        if (item != null &&
            item.imdbID != null &&
            seenIds.add(item.imdbID!)) {
          movies.add(item);
        }
      }

      if (!mounted) return;
      setState(() {
        _appliedFilters = aiResult.filters;
        _results = movies;
        _isLoading = false;
        if (movies.isEmpty) {
          _errorMessage =
              'Could not match AI suggestions in OMDb. Try another prompt.';
        }
      });
    } on GeminiSearchException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Something went wrong while searching. Please try again.';
      });
    }
  }
}
