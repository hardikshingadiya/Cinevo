import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/movie.dart';
import '../models/movie_details.dart';

class MovieApiService {
  static String get _apiKey => dotenv.env['OMDB_API_KEY'] ?? '';
  static const String _baseUrl = 'https://www.omdbapi.com/';

  static const Duration _timeout = Duration(seconds: 15);

  Future<Movie> searchMovies(String query) async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'apikey': _apiKey,
        's': query,
        'type': 'movie',
      },
    );

    final response = await http.get(uri).timeout(_timeout);

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonData =
      jsonDecode(response.body);

      return Movie.fromJson(jsonData);
    } else {
      throw Exception(
        'Failed to load movies: ${response.statusCode}',
      );
    }
  }


  Future<MovieDetails> getMovieDetails(String imdbId) async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'apikey': _apiKey,
        'i': imdbId,
        'plot': 'full',
      },
    );

    final response = await http.get(uri).timeout(_timeout);
    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonData =
      jsonDecode(response.body);

      final movieDetails = MovieDetails.fromJson(jsonData);

      if (movieDetails.response != 'True') {
        throw Exception(
          movieDetails.error ?? 'Unable to fetch movie details',
        );
      }

      return movieDetails;
    } else {
      throw Exception(
        'Failed to load movie details: ${response.statusCode}',
      );
    }
  }

  Future<({List<MovieItem> movies, Map<String, String> ratings})>
      fetchMoviesByIds(List<String> imdbIds) async {
    final results = await Future.wait(
      imdbIds.map((id) async {
        try {
          return await getMovieDetails(id);
        } catch (_) {
          return null;
        }
      }),
    );

    final movies = <MovieItem>[];
    final ratings = <String, String>{};

    for (final details in results) {
      if (details == null || details.imdbID == null) continue;
      final id = details.imdbID!;
      movies.add(
        MovieItem(
          imdbID: id,
          title: details.title,
          year: details.year,
          poster: details.poster,
        ),
      );
      final rating = details.imdbRating;
      if (rating != null && rating.isNotEmpty && rating != 'N/A') {
        ratings[id] = rating;
      }
    }

    return (movies: movies, ratings: ratings);
  }

  Future<MovieItem?> getMovieByTitle(String title, {String? year}) async {
    Future<MovieItem?> fetchWithYear(String? y) async {
      final params = <String, String>{
        'apikey': _apiKey,
        't': title,
        'type': 'movie',
        if (y != null && y.isNotEmpty) 'y': y,
      };
      final uri = Uri.parse(_baseUrl).replace(queryParameters: params);
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return null;

      final Map<String, dynamic> jsonData = jsonDecode(response.body);
      if (jsonData['Response']?.toString() != 'True') return null;

      final imdbId = jsonData['imdbID']?.toString();
      if (imdbId == null || imdbId.isEmpty) return null;

      return MovieItem(
        imdbID: imdbId,
        title: jsonData['Title']?.toString(),
        year: jsonData['Year']?.toString(),
        type: jsonData['Type']?.toString(),
        poster: jsonData['Poster']?.toString(),
      );
    }

    final exact = await fetchWithYear(year);
    if (exact != null || year == null || year.isEmpty) {
      return exact;
    }
    // Retry once without year in case regional release years differ.
    return fetchWithYear(null);
  }
}