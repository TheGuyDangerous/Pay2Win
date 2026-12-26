import 'package:flutter/material.dart';
import '../../../core/theme/colors.dart';
import 'dart:math' as math;

class SavingsProgressBar extends StatelessWidget {
  final double user1Savings;
  final double user2Savings;
  final String user1Name;
  final String user2Name;
  final String period;

  const SavingsProgressBar({
    super.key,
    required this.user1Savings,
    required this.user2Savings,
    required this.user1Name,
    required this.user2Name,
    required this.period,
  });

  @override
  Widget build(BuildContext context) {
    final winner = user1Savings > user2Savings ? user1Name : user2Name;
    final savingsDifference = (user1Savings - user2Savings).abs();
    
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDarkMode ? AppColors.white : AppColors.black;
    final textColor = isDarkMode ? AppColors.white : AppColors.black;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Savings Comparison ($period)',
          style: TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 16,
            letterSpacing: 1.2,
            fontFamily: 'SpaceMono',
            color: textColor,
          ),
        ),
        const SizedBox(height: 16),
        
        _buildSavingsBar(
          context,
          user1Name,
          user1Savings,
          textColor,
          borderColor,
          isDarkMode,
        ),
        const SizedBox(height: 12),
        
        _buildSavingsBar(
          context,
          user2Name,
          user2Savings,
          textColor.withAlpha((0.7 * 255).round()),
          borderColor,
          isDarkMode,
        ),
        const SizedBox(height: 16),
        
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor.withAlpha((0.5 * 255).round())),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: DotMatrixPainter(
                    dotColor: borderColor.withAlpha((0.1 * 255).round()),
                    spacing: 8,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    winner.toLowerCase() == 'you' 
                        ? 'You are winning by ₹${savingsDifference.toStringAsFixed(0)}'
                        : '$winner is winning by ₹${savingsDifference.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.normal,
                      fontSize: 14,
                      letterSpacing: 1.0,
                      fontFamily: 'SpaceMono',
                      color: winner.toLowerCase() == 'you' ? AppColors.red : textColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Keep saving to maintain your lead!',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 0.8,
                      fontFamily: 'SpaceMono',
                      color: textColor.withAlpha((0.7 * 255).round()),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(color: borderColor.withAlpha((0.5 * 255).round())),
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SAVINGS TREND',
                style: TextStyle(
                  fontWeight: FontWeight.normal,
                  letterSpacing: 1.2,
                  fontFamily: 'SpaceMono',
                  color: textColor,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Who saved more?',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.8,
                  fontFamily: 'SpaceMono',
                  color: textColor.withAlpha((0.6 * 255).round()),
                ),
              ),
              const SizedBox(height: 12),
              
              SizedBox(
                height: 120,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: DotMatrixPainter(
                          dotColor: borderColor.withAlpha((0.05 * 255).round()),
                          spacing: 10,
                        ),
                      ),
                    ),
                    
                    if (user1Savings != 0 || user2Savings != 0)
                      MonochromeSavingsChart(
                        user1Savings: user1Savings,
                        user2Savings: user2Savings,
                        isDarkMode: isDarkMode,
                        user1Name: user1Name,
                        user2Name: user2Name,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildSavingsBar(
    BuildContext context,
    String name,
    double savings,
    Color color,
    Color borderColor,
    bool isDarkMode,
  ) {
    final progress = (savings.abs() / 1000).clamp(0.0, 1.0);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name.toUpperCase(),
              style: TextStyle(
                fontWeight: FontWeight.normal,
                fontSize: 13,
                letterSpacing: 1.0,
                fontFamily: 'SpaceMono',
                color: color,
              ),
            ),
            Text(
              '₹${savings.toStringAsFixed(0)}',
              style: TextStyle(
                fontWeight: FontWeight.normal,
                fontSize: 14,
                letterSpacing: 1.0,
                fontFamily: 'SpaceMono',
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        
        Container(
          height: 10,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: Colors.transparent,
            border: Border.all(color: borderColor.withAlpha((0.3 * 255).round())),
          ),
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: CustomPaint(
                  painter: DotMatrixPainter(
                    dotColor: borderColor.withAlpha((0.1 * 255).round()),
                    spacing: 4,
                  ),
                  size: const Size.fromHeight(10),
                ),
              ),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    color: color,
                  ),
                ),
              ),
              ClipRect(
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: CustomPaint(
                      painter: DotMatrixPainter(
                        dotColor: isDarkMode ? Colors.black.withAlpha((0.1 * 255).round()) : Colors.white.withAlpha((0.3 * 255).round()),
                        spacing: 4,
                      ),
                      size: const Size.fromHeight(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class MonochromeSavingsChart extends StatelessWidget {
  final double user1Savings;
  final double user2Savings;
  final bool isDarkMode;
  final String user1Name;
  final String user2Name;
  
  const MonochromeSavingsChart({
    super.key, 
    required this.user1Savings, 
    required this.user2Savings,
    required this.isDarkMode,
    required this.user1Name,
    required this.user2Name,
  });
  
  @override
  Widget build(BuildContext context) {
    final barColor = isDarkMode ? AppColors.white : AppColors.black;
    final textColor = isDarkMode ? AppColors.white : AppColors.black;
    
    final double maxSavings = math.max(user1Savings.abs(), user2Savings.abs());
    final double user1Percentage = maxSavings > 0 ? user1Savings.abs() / maxSavings : 0;
    final double user2Percentage = maxSavings > 0 ? user2Savings.abs() / maxSavings : 0;
    
    final double user1BarHeight = math.max(10.0, 50.0 * user1Percentage);
    final double user2BarHeight = math.max(10.0, 50.0 * user2Percentage);
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '₹${user1Savings.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 14,
                  letterSpacing: 0.5,
                  fontFamily: 'SpaceMono',
                  color: textColor,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: user1BarHeight,
                width: 32,
                decoration: BoxDecoration(
                  color: barColor,
                  border: Border.all(color: barColor),
                ),
                child: CustomPaint(
                  painter: DotMatrixPainter(
                    dotColor: isDarkMode 
                      ? Colors.black.withAlpha((0.2 * 255).round()) 
                      : Colors.white.withAlpha((0.3 * 255).round()),
                    spacing: 6,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                user1Name,
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 0.8,
                  fontFamily: 'SpaceMono',
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
        
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 20),
              Container(
                height: 30,
                width: 1,
                color: barColor.withAlpha((0.3 * 255).round()),
              ),
              const SizedBox(height: 6),
              Text(
                'VS',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.0,
                  fontFamily: 'SpaceMono',
                  color: textColor.withAlpha((0.7 * 255).round()),
                ),
              ),
            ],
          ),
        ),
        
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '₹${user2Savings.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 14,
                  letterSpacing: 0.5,
                  fontFamily: 'SpaceMono',
                  color: textColor.withAlpha((0.7 * 255).round()),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: user2BarHeight,
                width: 32,
                decoration: BoxDecoration(
                  color: barColor.withAlpha((0.6 * 255).round()),
                  border: Border.all(color: barColor.withAlpha((0.6 * 255).round())),
                ),
                child: CustomPaint(
                  painter: DotMatrixPainter(
                    dotColor: isDarkMode 
                      ? Colors.black.withAlpha((0.2 * 255).round()) 
                      : Colors.white.withAlpha((0.3 * 255).round()),
                    spacing: 6,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                user2Name,
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 0.8,
                  fontFamily: 'SpaceMono',
                  color: textColor.withAlpha((0.7 * 255).round()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class DotMatrixPainter extends CustomPainter {
  final Color dotColor;
  final double spacing;

  DotMatrixPainter({
    required this.dotColor,
    required this.spacing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double dotSize = 1.0;
    
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        final paint = Paint()
          ..color = dotColor
          ..style = PaintingStyle.fill;
        
        canvas.drawCircle(Offset(x, y), dotSize, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
} 