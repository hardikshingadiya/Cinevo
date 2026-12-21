
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import '../../controllers/favorites_controller.dart';
import '../../models/movie.dart';
import '../../services/movie_api_service.dart';
import '../../utils/app_colors.dart';
import '../details/movie_details_screen.dart';
import '../favorites/favorites_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';
import '../search/smart_search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedPageIndex = 0;
  int currentPage = 0;
  final screens = const [HomeScreen()];
  final PageController _pageController = PageController();
  final MovieApiService _movieApiService = MovieApiService();
  List<MovieItem> heroMovies = [];
  List<MovieItem> popularMovies = [];
  List<MovieItem> trendingMovies = [];
  bool isLoading = true;
  List<MovieItem> searchResults = [];
  bool isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  String? errorMessage;
  final Map<String, String> _heroRatings = {};
  final Set<String> _fetchingHeroRatings = {};


  @override
  void dispose() {
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    fetchHomeMovies();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // App Bar
      appBar: selectedPageIndex == 0
          ? AppBar(
              // Title and Subtitle
              title: Padding(
                padding: const EdgeInsets.fromLTRB(10, 20, 10, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Cinevo",
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 25,
                        fontFamily: "Verdana",
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "Discover • Explore • Enjoy",
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontFamily: "Verdana",
                      ),
                    ),
                  ],
                ),
              ),

              // Notification Icon
              actions: [
                IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.iconSecondary,
                  ),
                  tooltip: 'Notifications',
                ),
              ],
              actionsPadding: EdgeInsets.all(10.0),
            )
          : null,

      // Body
      body: selectedPageIndex == 1
          ? FavoritesScreen(
              onBrowseMovies: () {
                setState(() => selectedPageIndex = 0);
              },
            )
          : selectedPageIndex == 2
              ? const ProfileScreen()
              : SingleChildScrollView(
        child: Column(
          children: [
            // Search Bar
            SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: TextField(
                keyboardType: TextInputType.text,
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: onSearch,
                onChanged: (value) {
                  if (value.trim().isEmpty && isSearching) {
                    setState(() {
                      isSearching = false;
                      searchResults = [];
                      errorMessage = null;
                    });
                  }
                },
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontFamily: "Verdana",
                ),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  prefixIconColor: AppColors.iconSecondary,

                  filled: true,
                  fillColor: AppColors.surfaceElevated,

                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSearching || _searchController.text.isNotEmpty)
                        IconButton(
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close_rounded),
                          color: AppColors.iconSecondary,
                          tooltip: 'Clear search',
                        ),
                      IconButton(
                        onPressed: () {
                          onSearch(_searchController.text);
                        },
                        icon: const Icon(Icons.arrow_circle_right_rounded),
                        color: AppColors.primary,
                      ),
                    ],
                  ),

                  hintText: "Search Movies, Shows, Actors..",
                  hintStyle: TextStyle(
                    color: AppColors.textSecondary,
                    fontFamily: "Verdana",
                  ),
                  hintMaxLines: 1,

                  contentPadding: const EdgeInsets.fromLTRB(5, 2, 5, 2),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.border),
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ),

            if (isSearching) ...[
              _buildSearchResultsSection(),
            ] else ...[
            // Hero Movies Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Column(
                children: [
                  SizedBox(
                    height: 400,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: heroMovies.length,

                      onPageChanged: (index) {
                        setState(() {
                          currentPage = index;
                        });
                        if (index < heroMovies.length) {
                          _fetchHeroRating(heroMovies[index].imdbID);
                        }
                      },

                      itemBuilder: (context, index) {
                        final movie = heroMovies[index];
                        return _buildHeroMovie(movie);
                      },
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Slider Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(heroMovies.length, (index) {
                      final isActive = index == currentPage;

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: isActive ? 21 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.primary
                              : AppColors.textMuted,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            // Popular Movies Section
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Popular Movies",
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: "Verdana",
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  SizedBox(
                    height: 240,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: popularMovies.length,
                      itemBuilder: (context, index) {
                        return _buildMovie(popularMovies[index]);
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Trending Movies Section
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Trending Movies",
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: "Verdana",
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  SizedBox(
                    height: 240,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: trendingMovies.length,
                      itemBuilder: (context, index) {
                        return _buildMovie(trendingMovies[index]);
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Smart Search Section
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 10, 15, 28),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SmartSearchScreen(),
                      ),
                    );
                  },
                  child: Ink(
                    height: 76,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.surfaceLight,
                          AppColors.surface,
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: AppColors.currentMode == AppThemeMode.dark
                                ? 0.32
                                : 0.06,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Clean Double-Ring Squircle AI Icon Badge (no muddy shadow)
                          Container(
                            width: 46,
                            height: 46,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.primaryLight,
                                    AppColors.primary,
                                  ],
                                ),
                              ),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.onPrimary,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'Smart Search',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.primary,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ],
          ],
        ),
      ),

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.border, width: 1),
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: AppColors.surface,
            indicatorColor: AppColors.primarySoft,
            indicatorShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.45),
                width: 1,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                color: selected ? AppColors.primary : AppColors.iconSecondary,
                size: 22,
              );
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                color: selected ? AppColors.primary : AppColors.textSecondary,
                fontSize: 11,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              );
            }),
          ),
          child: NavigationBar(
            height: 66,
            elevation: 0,
            selectedIndex: selectedPageIndex,
            onDestinationSelected: (index) {
              setState(() => selectedPageIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.local_movies_outlined),
                selectedIcon: Icon(Icons.local_movies_rounded),
                label: 'Movies',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_border_rounded),
                selectedIcon: Icon(Icons.favorite_rounded),
                label: 'Favorites',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Hero Builder for the Movies
  Widget _buildHeroMovie(MovieItem movie) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),

      child: Stack(
        fit: StackFit.expand,
        children: [
          // Movie Poster
          Image.network(movie.poster!, fit: BoxFit.cover),

          // Dark Gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.85),
                ],
              ),
            ),
          ),

          // Movie Information
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Movie Title
                Text(
                  movie.title!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    fontFamily: "Verdana",
                  ),
                ),

                const SizedBox(height: 8),

                // Rating + Year
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.rating,
                      size: 20,
                    ),

                    const SizedBox(width: 4),

                    Text(
                      _heroRatings[movie.imdbID] ?? '--',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Text(
                      movie.year!,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // View Details + Favorite Button
                Row(
                  children: [
                    SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        onPressed: () {
                          final imdbId = movie.imdbID;
                          if (imdbId == null || imdbId.isEmpty) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MovieDetailsScreen(
                                imdbId: imdbId,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text("View Details"),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildFavoriteToggleButton(movie, size: 42, radius: 12),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const List<String> _heroImdbIds = [
    'tt1375666', // Inception
    'tt0816692', // Interstellar
    'tt0468569', // The Dark Knight
    'tt15239678', // Dune: Part Two
    'tt6751668', // Parasite
  ];

  static const List<String> _trendingImdbIds = [
    'tt15398776', // Oppenheimer
    'tt9362722', // Spider-Man: Across the Spider-Verse
    'tt10366206', // John Wick: Chapter 4
    'tt6263850', // Deadpool & Wolverine
    'tt1517268', // Barbie
    'tt9218128', // Gladiator II
  ];

  Future<void> fetchHomeMovies() async {
    try {
      final results = await Future.wait([
        _movieApiService.fetchMoviesByIds(_heroImdbIds),
        _movieApiService.searchMovies('Avengers'),
        _movieApiService.fetchMoviesByIds(_trendingImdbIds),
      ]);

      if (!mounted) return;

      final heroResult =
          results[0] as ({List<MovieItem> movies, Map<String, String> ratings});
      final popularResult = results[1] as Movie;
      final trendingResult =
          results[2] as ({List<MovieItem> movies, Map<String, String> ratings});

      setState(() {
        heroMovies = heroResult.movies;
        _heroRatings.addAll(heroResult.ratings);
        popularMovies = popularResult.search ?? <MovieItem>[];
        trendingMovies = trendingResult.movies;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Something went wrong while loading movies.';
        isLoading = false;
      });
    }
  }


  Future<void> onSearch(String query) async {
    final trimmedQuery = query.trim();

    // Restore the original Home movies when search is cleared.
    if (trimmedQuery.isEmpty) {
      setState(() {
        searchResults = [];
        isSearching = false;
        errorMessage = null;
      });
      return;
    }

    setState(() {
      isSearching = true;
      isLoading = true;
      errorMessage = null;
      searchResults = [];
    });

    try {
      final result =
      await _movieApiService.searchMovies(trimmedQuery);

      if (!mounted) return;

      setState(() {
        if (result.response == 'True') {
          searchResults = result.search ?? <MovieItem>[];
          if (searchResults.isNotEmpty) {
            _fetchHeroRating(searchResults.first.imdbID);
          }
        } else {
          searchResults = [];
          errorMessage = result.error ?? 'No movies found.';
        }

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        searchResults = [];
        isLoading = false;
        errorMessage = 'Unable to search movies. Check your connection.';
      });
    }
  }


  Future<void> _fetchHeroRating(String? imdbId) async {
    if (imdbId == null ||
        imdbId.isEmpty ||
        _heroRatings.containsKey(imdbId) ||
        _fetchingHeroRatings.contains(imdbId)) {
      return;
    }
    _fetchingHeroRatings.add(imdbId);
    try {
      final details = await _movieApiService.getMovieDetails(imdbId);
      if (!mounted) return;
      final rating = details.imdbRating;
      if (rating != null && rating.isNotEmpty && rating != 'N/A') {
        setState(() {
          _heroRatings[imdbId] = rating;
        });
      }
    } catch (_) {
      // Ignore rating fetch errors silently; fallback remains '--'.
    } finally {
      _fetchingHeroRatings.remove(imdbId);
    }
  }

  Widget _buildMovie(MovieItem movie) {
    return GestureDetector(

      onTap: () {
        final imdbId = movie.imdbID;
        if (imdbId == null || imdbId.isEmpty) {
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailsScreen(
              imdbId: imdbId,
            ),
          ),
        );
      },

      child: Container(
        width: 150,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    movie.poster ?? '',
                    width: 150,
                    height: 190,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 150,
                        height: 190,
                        color: AppColors.surface,
                        child: Icon(
                          Icons.movie_outlined,
                          color: AppColors.textSecondary,
                          size: 40,
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: _buildFavoriteToggleButton(
                    movie,
                    size: 32,
                    radius: 10,
                    iconSize: 18,
                  ),
                ),
              ],
            ),
      
            const SizedBox(height: 8),
      
            Text(
              movie.title ?? 'Unknown Movie',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontFamily: 'Verdana',
                fontSize: 15,
              ),
            ),
      
            const SizedBox(height: 4),
      
            Text(
              movie.year ?? '',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontFamily: 'Verdana',
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      isSearching = false;
      isLoading = false;
      searchResults = [];
      errorMessage = null;
    });
  }

  Widget _buildSearchResultsSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Search Results (${searchResults.length})',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontFamily: 'Verdana',
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: _clearSearch,
                child: Text(
                  'Clear',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontFamily: 'Verdana',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (errorMessage != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                errorMessage!,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontFamily: 'Verdana',
                  fontSize: 13,
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: searchResults.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 12,
                childAspectRatio: 0.62,
              ),
              itemBuilder: (context, index) {
                final movie = searchResults[index];
                return _buildSearchResultCard(movie);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSearchResultCard(MovieItem movie) {
    final posterUrl = movie.poster ?? '';
    final hasPoster = posterUrl.isNotEmpty && posterUrl != 'N/A';

    return GestureDetector(
      onTap: () {
        final imdbId = movie.imdbID;
        if (imdbId == null || imdbId.isEmpty) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailsScreen(imdbId: imdbId),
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
                          errorBuilder: (_, __, ___) => Container(
                            color: AppColors.surface,
                            child: Icon(
                              Icons.movie_outlined,
                              color: AppColors.textSecondary,
                              size: 40,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.surface,
                          child: Icon(
                            Icons.movie_outlined,
                            color: AppColors.textSecondary,
                            size: 40,
                          ),
                        ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: _buildFavoriteToggleButton(
                    movie,
                    size: 32,
                    radius: 10,
                    iconSize: 18,
                  ),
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
              fontWeight: FontWeight.bold,
              fontFamily: 'Verdana',
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            movie.year ?? '',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontFamily: 'Verdana',
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteToggleButton(
    MovieItem movie, {
    double size = 36,
    double radius = 10,
    double iconSize = 20,
  }) {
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
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.backgroundDark.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(radius),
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
            size: iconSize,
          ),
        ),
      );
    });
  }

}
