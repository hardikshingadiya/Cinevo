class Movie {
  List<MovieItem>? search;
  String? totalResults;
  String? response;
  String? error;

  Movie({
    this.search,
    this.totalResults,
    this.response,
    this.error,
  });

  Movie.fromJson(Map<String, dynamic> json) {
    final List<dynamic>? movies = json['Search'] as List<dynamic>?;
    if (movies != null) {
      search = movies
          .map(
            (item) => MovieItem.fromJson(
          item as Map<String, dynamic>,
        ),
      )
          .toList();
    }

    totalResults = json['totalResults']?.toString();
    response = json['Response']?.toString();
    error = json['Error']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};

    if (search != null) {
      data['Search'] =
          search!.map((v) => v.toJson()).toList();
    }

    data['totalResults'] = totalResults;
    data['Response'] = response;
    data['Error'] = error;

    return data;
  }
}

class MovieItem {
  String? title;
  String? year;
  String? imdbID;
  String? type;
  String? poster;

  MovieItem({
    this.title,
    this.year,
    this.imdbID,
    this.type,
    this.poster,
  });

  MovieItem.fromJson(Map<String, dynamic> json) {
    title = json['Title']?.toString();
    year = json['Year']?.toString();
    imdbID = json['imdbID']?.toString();
    type = json['Type']?.toString();
    poster = json['Poster']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};

    data['Title'] = title;
    data['Year'] = year;
    data['imdbID'] = imdbID;
    data['Type'] = type;
    data['Poster'] = poster;

    return data;
  }
}