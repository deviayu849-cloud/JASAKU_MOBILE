import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../utils/formatters.dart';

class ReviewsScreen extends StatelessWidget {
  final double averageRating;
  final int totalReviews;
  final String customerSatisfaction;
  final Map<int, int> ratingBreakdown;
  final List<dynamic> reviewsList;

  const ReviewsScreen({
    super.key,
    this.averageRating = 0.0,
    this.totalReviews = 0,
    this.customerSatisfaction = 'Cukup',
    this.ratingBreakdown = const {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
    this.reviewsList = const [],
  });

  String _formatCreatedAt(dynamic raw) {
    if (raw == null) return '-';
    final s = raw.toString().trim();
    if (s.isEmpty) return '-';
    final dt = DateTime.tryParse(s);
    if (dt != null) return formatDate(dt);
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. HEADER: Rating & Review (persis Web)
          Row(
            children: [
              const Icon(Icons.star_outline_rounded,
                  color: AppColors.blue400, size: 24),
              const SizedBox(width: 10),
              Text(
                'Rating & Review',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. KARTU RATING RATA-RATA (5 Bintang Besar)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final filled = index < averageRating.round();
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Icon(
                        filled ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 36,
                        color: const Color(0xFFFACC15),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Text(
                  '${averageRating.toStringAsFixed(1)}/5.0',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rating Rata-rata',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 3. ROW: TOTAL REVIEW + KEPUASAN PELANGGAN
          Row(
            children: [
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                  decoration: BoxDecoration(
                    color: AppColors.cardOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$totalReviews',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Total Review',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.cardOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.thumb_up_outlined,
                        color: AppColors.success,
                        size: 22,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kepuasan Pelanggan',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondaryOf(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        customerSatisfaction,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 4. CARD BREAKDOWN RATING (persis Web)
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.show_chart_rounded,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Text(
                        'Breakdown Rating',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      for (var star = 5; star >= 1; star--) ...[
                        _breakdownRow(
                          context,
                          star: star,
                          count: ratingBreakdown[star] ?? 0,
                          isDark: isDark,
                        ),
                        if (star > 1) const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 5. CARD ULASAN PELANGGAN (persis Web)
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.chat_bubble_outline_rounded,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Text(
                        'Ulasan Pelanggan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                if (reviewsList.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 32),
                    child: Center(
                      child: Text(
                        'Belum ada ulasan dari pelanggan.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < reviewsList.length; i++) ...[
                        _reviewRow(context, reviewsList[i]),
                        if (i < reviewsList.length - 1)
                          Divider(
                              height: 1, color: AppColors.borderOf(context)),
                      ],
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _breakdownRow(
    BuildContext context, {
    required int star,
    required int count,
    required bool isDark,
  }) {
    final ratio = totalReviews > 0 ? (count / totalReviews).clamp(0.0, 1.0) : 0.0;
    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            '$star Star',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 12,
              backgroundColor: isDark
                  ? const Color(0xFF334155)
                  : const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(
                isDark
                    ? const Color(0xFFB48A2C)
                    : const Color(0xFFF59E0B),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 24,
          child: Text(
            '$count',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _reviewRow(BuildContext context, dynamic raw) {
    final item = raw is Map ? raw : <String, dynamic>{};
    final customerName = item['customer_name']?.toString() ?? 'Pelanggan';
    final serviceName = item['service_name']?.toString() ?? '';
    final rating = (int.tryParse('${item['rating'] ?? 5}') ?? 5).clamp(1, 5);
    final comment = item['review']?.toString() ?? '';
    final createdAt = _formatCreatedAt(item['created_at']);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customerName,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      createdAt,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (idx) => Icon(
                    idx < rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 16,
                    color: const Color(0xFFFACC15),
                  ),
                ),
              ),
            ],
          ),
          if (serviceName.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              serviceName,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.brandBlue(context),
              ),
            ),
          ],
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              comment,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.textSecondaryOf(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
