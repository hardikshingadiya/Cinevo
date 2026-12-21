
class MovieDetails {
  String? imdbID;
  String? title;
  String? year;
  String? rated;
  String? released;
  String? runtime;
  String? genre;
  String? director;
  String? writer;
  String? actors;
  String? plot;
  String? language;
  String? poster;
  String? imdbRating;
  String? imdbVotes;
  String? response;
  String? error;

  MovieDetails({
    this.imdbID,
    this.title,
    this.year,
    this.rated,
    this.released,
    this.runtime,
    this.genre,
    this.director,
    this.writer,
    this.actors,
    this.plot,
    this.language,
    this.poster,
    this.imdbRating,
    this.imdbVotes,
    this.response,
    this.error,
  });


  MovieDetails.fromJson(Map<String, dynamic> json) {
    imdbID = json['imdbID']?.toString();
    title = json['Title']?.toString();
    year = json['Year']?.toString();
    rated = json['Rated']?.toString();
    released = json['Released']?.toString();
    runtime = json['Runtime']?.toString();
    genre = json['Genre']?.toString();
    director = json['Director']?.toString();
    writer = json['Writer']?.toString();
    actors = json['Actors']?.toString();
    plot = json['Plot']?.toString();
    language = json['Language']?.toString();
    poster = json['Poster']?.toString();
    imdbRating = json['imdbRating']?.toString();
    imdbVotes = json['imdbVotes']?.toString();
    response = json['Response']?.toString();
    error = json['Error']?.toString();
  }

}