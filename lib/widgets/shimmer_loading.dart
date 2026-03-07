import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerMessageLoading extends StatelessWidget {
  const ShimmerMessageLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          children: List.generate(
            3,
            (i) => _buildShimmerBubble(isLeft: i.isEven, height: 40.0 + i * 8),
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerBubble({required bool isLeft, required double height}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            isLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isLeft) ...[
            const CircleAvatar(radius: 16, backgroundColor: Colors.white),
            const SizedBox(width: 8),
          ],
          if (!isLeft) const SizedBox(width: 60),
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              children: [
                if (isLeft)
                  Container(
                    height: 10,
                    width: 80,
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                Container(
                  height: height,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ],
            ),
          ),
          if (isLeft) const SizedBox(width: 60),
          if (!isLeft) const SizedBox(width: 8),
        ],
      ),
    );
  }
}
