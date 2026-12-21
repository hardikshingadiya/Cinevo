import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/reviews_controller.dart';
import '../models/review_record.dart';
import '../utils/app_colors.dart';

Future<void> showWriteReviewSheet(
  BuildContext context, {
  required String movieId,
  required String movieTitle,
  ReviewRecord? existingReview,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.transparent,
    builder: (_) => WriteReviewSheet(
      movieId: movieId,
      movieTitle: movieTitle,
      existingReview: existingReview,
    ),
  );
}

class WriteReviewSheet extends StatefulWidget {
  final String movieId;
  final String movieTitle;
  final ReviewRecord? existingReview;

  const WriteReviewSheet({
    super.key,
    required this.movieId,
    required this.movieTitle,
    this.existingReview,
  });

  @override
  State<WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<WriteReviewSheet> {
  late ReviewVerdict _selectedVerdict;
  late final TextEditingController _commentController;
  late final TextEditingController _usernameController;
  late final bool _needsUsername;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final controller = Get.find<ReviewsController>();
    _needsUsername = !controller.hasDisplayName;
    _selectedVerdict = widget.existingReview?.verdict ?? ReviewVerdict.good;
    _commentController = TextEditingController(
      text: widget.existingReview?.comment ?? '',
    );
    _usernameController = TextEditingController(
      text: controller.currentDisplayName,
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ReviewsController>();
    final isEditing = widget.existingReview != null;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final systemBottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + bottomInset + systemBottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1.2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing ? 'Edit Your Review' : 'Write a Review',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontFamily: 'Verdana',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.movieTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontFamily: 'Verdana',
                        ),
                      ),
                    ],
                  ),
                ),
                if (isEditing)
                  Obx(() {
                    final busy = controller.isSubmitting.value;
                    return IconButton(
                      onPressed: busy
                          ? null
                          : () async {
                              await controller.deleteMyReview(widget.movieId);
                              if (context.mounted) Navigator.pop(context);
                            },
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                      ),
                      tooltip: 'Delete review',
                    );
                  }),
              ],
            ),

            const SizedBox(height: 20),

            if (_needsUsername) ...[
              Text(
                'Your Username',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontFamily: 'Verdana',
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _usernameController,
                maxLength: 30,
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontFamily: 'Verdana',
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surfaceElevated,
                  counterText: '',
                  hintText: 'Choose a public name for reviews',
                  hintStyle: TextStyle(
                    color: AppColors.textMuted,
                    fontFamily: 'Verdana',
                    fontSize: 13,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.border),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Verdict Selector
            Text(
              'Select Verdict',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontFamily: 'Verdana',
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ReviewVerdict.values.map((verdict) {
                final isSelected = _selectedVerdict == verdict;
                return GestureDetector(
                  onTap: () => setState(() => _selectedVerdict = verdict),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? verdict.color.withValues(alpha: 0.18)
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? verdict.color : AppColors.border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          verdict.icon,
                          size: 15,
                          color: isSelected
                              ? verdict.color
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          verdict.label,
                          style: TextStyle(
                            color: isSelected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontFamily: 'Verdana',
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // Comment Input
            Text(
              'Your Review',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontFamily: 'Verdana',
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentController,
              maxLines: 4,
              maxLength: 500,
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
              style: TextStyle(
                color: AppColors.textPrimary,
                fontFamily: 'Verdana',
                fontSize: 13,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surfaceElevated,
                hintText: 'Share your thoughts on this movie...',
                hintStyle: TextStyle(
                  color: AppColors.textMuted,
                  fontFamily: 'Verdana',
                  fontSize: 13,
                ),
                counterStyle: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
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

            if (_validationError != null) ...[
              const SizedBox(height: 6),
              Text(
                _validationError!,
                style: TextStyle(
                  color: AppColors.error,
                  fontFamily: 'Verdana',
                  fontSize: 12,
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Submit Button
            Obx(() {
              final busy = controller.isSubmitting.value;
              return SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: busy ? null : () => _submit(controller),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: busy
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : Text(
                          isEditing ? 'Update Review' : 'Post Review',
                          style: const TextStyle(
                            fontFamily: 'Verdana',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              );
            }),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _submit(ReviewsController controller) async {
    String? username;
    if (_needsUsername) {
      username = _usernameController.text.trim();
      if (username.length < 2) {
        setState(
          () => _validationError = 'Please enter a username (min 2 characters).',
        );
        return;
      }
    }

    final text = _commentController.text.trim();
    if (text.isEmpty) {
      setState(() => _validationError = 'Please write a short review.');
      return;
    }

    final ok = await controller.submitReview(
      movieId: widget.movieId,
      verdict: _selectedVerdict,
      comment: text,
      username: username,
      movieTitle: widget.movieTitle,
    );

    if (ok && mounted) {
      Navigator.pop(context);
    } else if (mounted && controller.errorMessage.value != null) {
      setState(() => _validationError = controller.errorMessage.value);
    }
  }
}
