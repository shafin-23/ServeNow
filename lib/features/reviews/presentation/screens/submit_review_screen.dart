import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../bookings/data/models/booking_model.dart';
import '../../data/models/review_model.dart';
import '../providers/review_controller.dart';

class SubmitReviewScreen extends ConsumerStatefulWidget {
  final BookingModel booking;
  final ReviewModel? existingReview;

  const SubmitReviewScreen({
    super.key,
    required this.booking,
    this.existingReview,
  });

  @override
  ConsumerState<SubmitReviewScreen> createState() =>
      _SubmitReviewScreenState();
}

class _SubmitReviewScreenState
    extends ConsumerState<SubmitReviewScreen> {
  final TextEditingController _commentController =
  TextEditingController();

  int _rating = 0;

  bool get _isEditing => widget.existingReview != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingReview;
    if (existing != null) {
      _rating = existing.rating;
      _commentController.text = existing.comment ?? '';
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a star rating.'),
        ),
      );
      return;
    }

    try {
      if (_isEditing) {
        await ref.read(reviewControllerProvider.notifier).updateReview(
          reviewId: widget.existingReview!.id,
          bookingId: widget.booking.id,
          serviceId: widget.booking.serviceId,
          providerId: widget.booking.providerId,
          rating: _rating,
          comment: _commentController.text.trim(),
        );
      } else {
        await ref.read(reviewControllerProvider.notifier).submitReview(
          bookingId: widget.booking.id,
          serviceId: widget.booking.serviceId,
          providerId: widget.booking.providerId,
          rating: _rating,
          comment: _commentController.text.trim(),
        );
      }

      if (!mounted) return;

      final result = ref.read(reviewControllerProvider);

      if (result.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to ${_isEditing ? 'update' : 'submit'} review: ${result.error}',
            ),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Your review has been updated successfully!'
                : 'Your review has been submitted successfully!',
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Something went wrong: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(
      reviewControllerProvider.select(
            (state) => state.isLoading,
      ),
    );

    final isCompleted =
        widget.booking.status.toLowerCase() == 'completed';

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Review' : 'Write a Review'),
      ),
      body: SafeArea(
        child: !isCompleted
            ? const Center(
          child: Text(
            'You can review only completed bookings.',
            textAlign: TextAlign.center,
          ),
        )
            : SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),

              const Center(
                child: Icon(
                  Icons.rate_review_outlined,
                  size: 64,
                  color: Color(0xFF059669),
                ),
              ),

              const SizedBox(height: 20),

              const Center(
                child: Text(
                  'How was your experience?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              const Center(
                child: Text(
                  'Your feedback helps other customers.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF64748B),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              const Center(
                child: Text(
                  'Rate your experience',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final starNumber = index + 1;

                    return IconButton(
                      onPressed: isLoading
                          ? null
                          : () {
                        setState(() {
                          _rating = starNumber;
                        });
                      },
                      icon: Icon(
                        starNumber <= _rating
                            ? Icons.star
                            : Icons.star_border,
                        color: const Color(0xFFF59E0B),
                        size: 38,
                      ),
                    );
                  }),
                ),
              ),

              Center(
                child: Text(
                  _rating == 0
                      ? 'Select your rating'
                      : '$_rating out of 5 stars',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'Write your review',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: _commentController,
                enabled: !isLoading,
                maxLines: 5,
                maxLength: 1000,
                decoration: InputDecoration(
                  hintText:
                  'Share your experience with this service...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading || !isCompleted
                      ? null
                      : _submitReview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : Text(
                    _isEditing ? 'Update Review' : 'Submit Review',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
