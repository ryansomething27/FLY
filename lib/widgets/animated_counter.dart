import 'package:flutter/material.dart';
import 'dart:math' as math;

class AnimatedCounter extends StatefulWidget {
  final int value;
  final Duration duration;
  final TextStyle? style;
  final String? prefix;
  final String? suffix;
  
  const AnimatedCounter({
    super.key,
    required this.value,
    this.duration = const Duration(milliseconds: 800),
    this.style,
    this.prefix,
    this.suffix,
  });
  
  @override
  State<AnimatedCounter> createState() => _AnimatedCounterState();
}

class _AnimatedCounterState extends State<AnimatedCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int _previousValue = 0;
  
  @override
  void initState() {
    super.initState();
    _previousValue = widget.value;
    
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );
    
    _animation = Tween<double>(
      begin: _previousValue.toDouble(),
      end: widget.value.toDouble(),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
    
    _controller.forward();
  }
  
  @override
  void didUpdateWidget(AnimatedCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (oldWidget.value != widget.value) {
      _previousValue = oldWidget.value;
      
      _animation = Tween<double>(
        begin: _previousValue.toDouble(),
        end: widget.value.toDouble(),
      ).animate(CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ));
      
      _controller.forward(from: 0);
    }
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final isIncreasing = widget.value > _previousValue;
        final changeAmount = (widget.value - _previousValue).abs();
        
        // Add subtle color animation for changes
        Color textColor = widget.style?.color ?? Colors.black;
        if (changeAmount > 0 && _controller.isAnimating) {
          if (isIncreasing) {
            final lerpedColor = Color.lerp(
              Colors.green,
              widget.style?.color ?? Colors.black,
              _animation.value / widget.value,
            );
            textColor = lerpedColor ?? textColor;
          } else {
            final lerpedColor = Color.lerp(
              Colors.red,
              widget.style?.color ?? Colors.black,
              _animation.value / widget.value,
            );
            textColor = lerpedColor ?? textColor;
          }
        }
        
        // Add scale effect for large changes
        double scale = 1.0;
        if (changeAmount > 10 && _controller.isAnimating) {
          scale = 1.0 + (math.sin(_controller.value * math.pi) * 0.1);
        }
        
        return Transform.scale(
          scale: scale,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              if (widget.prefix != null)
                Text(
                  widget.prefix!,
                  style: widget.style,
                ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  begin: _previousValue.toDouble(),
                  end: widget.value.toDouble(),
                ),
                duration: widget.duration,
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  // Format number with commas
                  final formattedValue = _formatNumber(value.round());
                  
                  return Text(
                    formattedValue,
                    style: widget.style?.copyWith(color: textColor) ??
                        TextStyle(color: textColor),
                  );
                },
              ),
              if (widget.suffix != null)
                Text(
                  widget.suffix!,
                  style: widget.style,
                ),
              
              // Show change indicator for significant changes
              if (changeAmount > 5 && _controller.isAnimating)
                AnimatedOpacity(
                  opacity: 1.0 - _controller.value,
                  duration: const Duration(milliseconds: 300),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      isIncreasing ? '+$changeAmount' : '-$changeAmount',
                      style: TextStyle(
                        fontSize: (widget.style?.fontSize ?? 16) * 0.7,
                        color: isIncreasing ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
  
  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    } else {
      // Add commas for numbers
      final str = number.toString();
      final buffer = StringBuffer();
      int counter = 0;
      
      for (int i = str.length - 1; i >= 0; i--) {
        buffer.write(str[i]);
        counter++;
        if (counter == 3 && i != 0) {
          buffer.write(',');
          counter = 0;
        }
      }
      
      return buffer.toString().split('').reversed.join();
    }
  }
}
