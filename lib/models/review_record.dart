import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

enum ReviewVerdict {
  disaster,
  oneTimeWatch,
  good,
  best,
  masterpiece;

  String get label {
    switch (this) {
      case ReviewVerdict.disaster:
        return 'Disaster';
      case ReviewVerdict.oneTimeWatch:
        return 'One Time Watch';
      case ReviewVerdict.good:
        return 'Good';
      case ReviewVerdict.best:
        return 'Best';
      case ReviewVerdict.masterpiece:
        return 'Masterpiece';
    }
  }

  Color get color {
    switch (this) {
      case ReviewVerdict.disaster:
        return const Color(0xFFFF4D5A);
      case ReviewVerdict.oneTimeWatch:
        return const Color(0xFF94A3B8);
      case ReviewVerdict.good:
        return const Color(0xFF35D49A);
      case ReviewVerdict.best:
        return const Color(0xFF38BDF8);
      case ReviewVerdict.masterpiece:
        return const Color(0xFFE5A00D);
    }
  }

  IconData get icon {
    switch (this) {
      case ReviewVerdict.disaster:
        return Icons.thumb_down_alt_rounded;
      case ReviewVerdict.oneTimeWatch:
        return Icons.remove_circle_outline_rounded;
      case ReviewVerdict.good:
        return Icons.thumb_up_alt_rounded;
      case ReviewVerdict.best:
        return Icons.verified_rounded;
      case ReviewVerdict.masterpiece:
        return Icons.auto_awesome_rounded;
    }
  }

  static ReviewVerdict fromKey(String? key) {
    return ReviewVerdict.values.firstWhere(
      (v) => v.name == key,
      orElse: () => ReviewVerdict.good,
    );
  }
}

enum ReviewSyncStatus {
  synced,
  pendingUpsert,
  pendingDelete,
}

class ReviewRecord {
  final String id;
  final String movieId;
  final String userId;
  final String authorName;
  final ReviewVerdict verdict;
  final String comment;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ReviewSyncStatus syncStatus;
  final bool isDeleted;

  const ReviewRecord({
    required this.id,
    required this.movieId,
    required this.userId,
    required this.authorName,
    required this.verdict,
    required this.comment,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = ReviewSyncStatus.pendingUpsert,
    this.isDeleted = false,
  });

  static String composeId(String movieId, String userId) =>
      '${movieId}_$userId';

  ReviewRecord copyWith({
    String? id,
    String? movieId,
    String? userId,
    String? authorName,
    ReviewVerdict? verdict,
    String? comment,
    DateTime? createdAt,
    DateTime? updatedAt,
    ReviewSyncStatus? syncStatus,
    bool? isDeleted,
  }) {
    return ReviewRecord(
      id: id ?? this.id,
      movieId: movieId ?? this.movieId,
      userId: userId ?? this.userId,
      authorName: authorName ?? this.authorName,
      verdict: verdict ?? this.verdict,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'movie_id': movieId,
      'user_id': userId,
      'author_name': authorName,
      'verdict': verdict.name,
      'comment': comment,
      'created_at': createdAt.toUtc().millisecondsSinceEpoch,
      'updated_at': updatedAt.toUtc().millisecondsSinceEpoch,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  factory ReviewRecord.fromSqliteMap(Map<String, dynamic> map) {
    final statusName = map['sync_status'] as String? ?? 'synced';
    final status = ReviewSyncStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => ReviewSyncStatus.synced,
    );

    return ReviewRecord(
      id: map['id'] as String,
      movieId: map['movie_id'] as String,
      userId: map['user_id'] as String,
      authorName: map['author_name'] as String? ?? 'User',
      verdict: ReviewVerdict.fromKey(map['verdict'] as String?),
      comment: map['comment'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        map['updated_at'] as int,
        isUtc: true,
      ),
      syncStatus: status,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
    );
  }
}
