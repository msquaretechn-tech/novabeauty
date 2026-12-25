import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';

/// Bottom sheet asking for a 1-5 star rating and an optional review.
/// Returns null when dismissed.
Future<({int rating, String text})?> showRatingSheet(
  BuildContext context, {
  required String title,
  String heading = 'Rate your order',
}) {
  return showModalBottomSheet<({int rating, String text})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _RatingSheet(title: title, heading: heading),
  );
}

class _RatingSheet extends StatefulWidget {
  final String title;
  final String heading;

  const _RatingSheet({required this.title, required this.heading});

  @override
  State<_RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<_RatingSheet> {
  int _rating = 0;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.heading, style: AppTextStyles.h2),
            const SizedBox(height: 4),
            Text(
              widget.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  GestureDetector(
                    onTap: () => setState(() => _rating = i),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(
                        i <= _rating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 36,
                        color: AppColors.gold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              maxLines: 3,
              minLines: 2,
              decoration: const InputDecoration(
                hintText: 'Share your experience (optional)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: CustomButton(
                label: 'Submit Rating',
                onPressed: () {
                  if (_rating < 1) {
                    context.showMessage('Please select a star rating.');
                    return;
                  }
                  Navigator.pop(context, (rating: _rating, text: _text.text));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
