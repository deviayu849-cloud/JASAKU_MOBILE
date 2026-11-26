import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../widgets/app_empty_state.dart';

class ReviewsScreen extends StatelessWidget {
  // Data dummy atau bisa disesuaikan dengan data real dari API review Anda
  final double averageRating;
  final int totalReviews;
  final String customerSatisfaction;
  final Map<int, int> ratingBreakdown; // Contoh: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0}
  final List<dynamic> reviewsList;

  const ReviewsScreen({
    super.key,
    this.averageRating = 0.0,
    this.totalReviews = 0,
    this.customerSatisfaction = 'Cukup',
    this.ratingBreakdown = const {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
    this.reviewsList = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rating & Review'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- 3 KARTU RINGKASAN ATAS ---
          Row(
            children: [
              // 1. Kartu Rating Rata-rata
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          5,
                              (index) => Icon(
                            index < averageRating.floor()
                                ? Icons.star
                                : Icons.star_border_rounded,
                            size: 16,
                            color: Colors.amber,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${averageRating.toStringAsFixed(1)}/5.0',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Rating Rata-rata',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // 2. Kartu Total Review
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        totalReviews.toString(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Total Review',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // 3. Kartu Kepuasan Pelanggan
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.thumb_up_alt_outlined,
                          size: 20, color: Colors.green),
                      const SizedBox(height: 6),
                      Text(
                        customerSatisfaction,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Kepuasan',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // --- SECTION BREAKDOWN RATING ---
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.bar_chart_rounded,
                            size: 16, color: AppColors.primary),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Breakdown Rating',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  // Baris Bintang 5 & 4
                  Row(
                    children: [
                      Expanded(
                        child: _breakdownBar(
                            '5 Star', ratingBreakdown[5] ?? 0, totalReviews),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _breakdownBar(
                            '4 Star', ratingBreakdown[4] ?? 0, totalReviews),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Baris Bintang 3 & 2
                  Row(
                    children: [
                      Expanded(
                        child: _breakdownBar(
                            '3 Star', ratingBreakdown[3] ?? 0, totalReviews),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _breakdownBar(
                            '2 Star', ratingBreakdown[2] ?? 0, totalReviews),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Baris Bintang 1
                  Row(
                    children: [
                      Expanded(
                        child: _breakdownBar(
                            '1 Star', ratingBreakdown[1] ?? 0, totalReviews),
                      ),
                      const Expanded(child: SizedBox()), // Spacer seimbang
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // --- SECTION ULASAN PELANGGAN ---
          const Row(
            children: [
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Ulasan Pelanggan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (reviewsList.isEmpty)
            const AppEmptyState(
              icon: Icons.rate_review_outlined,
              title: 'Belum Ada Ulasan',
              description:
              'Ulasan dari pelanggan yang telah menggunakan jasa Anda akan tampil di sini.',
            )
          else
            ...reviewsList.map((review) => _reviewCard(review)),
        ],
      ),
    );
  }

  // Widget untuk Progress Bar Breakdown Rating
  Widget _breakdownBar(String label, int count, int total) {
    double percentage = total > 0 ? count / total : 0.0;

    return Row(
      children: [
        SizedBox(
          width: 50,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 20,
          child: Text(
            count.toString(),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  // Widget Kartu Ulasan Satuan
  Widget _reviewCard(dynamic review) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  review['customer_name'] ?? 'Pelanggan',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                        (index) => Icon(
                      index < (review['rating'] ?? 0)
                          ? Icons.star
                          : Icons.star_border_rounded,
                      size: 14,
                      color: Colors.amber,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              review['comment'] ?? 'Tidak ada komentar.',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
