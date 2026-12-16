import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/helpers/progress_visuals_helper.dart';

class FoodQuantitySelector extends StatefulWidget {
  final double initialValue;
  final double min;
  final double max;
  final double step;
  final int precision;
  final void Function(double oldValue, double newValue)? onChanged;
  final double buttonSize;
  final Color? buttonColor;
  final bool enableHoldToRepeat;

  const FoodQuantitySelector({
    super.key,
    required this.initialValue,
    this.min = 0.0,
    this.max = 100,
    this.step = 1.0,
    this.precision = 0,
    this.onChanged,
    this.buttonSize = 28.0,
    this.buttonColor = Colors.grey,
    this.enableHoldToRepeat = true,
  })  : assert(min <= max),
        assert(precision >= 0);

  @override
  State<FoodQuantitySelector> createState() => _FoodQuantitySelectorState();
}

class _FoodQuantitySelectorState extends State<FoodQuantitySelector> {
  late double _value;
  Timer? _syncReconcileTimer;

  @override
  void initState() {
    super.initState();
    _value = _clamp(widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant FoodQuantitySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue) {
      final incoming = _clamp(widget.initialValue);
      if ((incoming - _value).abs() <= 1e-12) {
        _syncReconcileTimer?.cancel();
        _syncReconcileTimer = null;
      } else if (_syncReconcileTimer == null || !_syncReconcileTimer!.isActive) {
        _setValue(incoming, notify: false);
      }
    }
  }

  double _clamp(double v) => v.isNaN ? widget.min : v.clamp(widget.min, widget.max);

  String _format(double v) => trimTrailingZero(v);

  void _setValue(double v, {bool notify = true}) {
    final next = _clamp(v);
    if ((next - _value).abs() > 1e-12) {
      final old = _value;
      setState(() {
        _value = next;
      });
      if (notify) {
        _syncReconcileTimer?.cancel();
        _syncReconcileTimer = Timer(const Duration(milliseconds: 350), () {
          if (!mounted) return;
          final settled = _clamp(widget.initialValue);
          if ((settled - _value).abs() > 1e-12) {
            _setValue(settled, notify: false);
          }
        });
        widget.onChanged?.call(old, next);
      }
    }
  }

  void _changeBy(double delta, {bool notify = true}) {
    _setValue(_value + delta, notify: notify);
  }

  @override
  void dispose() {
    _syncReconcileTimer?.cancel();
    _syncReconcileTimer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final iconColor = theme.colorScheme.onSurfaceVariant;
    final backgroundColor = theme.colorScheme.surfaceContainerHighest;
    final activeButtonColor = theme.colorScheme.primary;
    final activeIconColor = theme.colorScheme.onPrimary;

    return Semantics(
      label: 'Quantity selector',
      value: _format(_value),
      increasedValue: _format(_clamp(_value + widget.step)),
      decreasedValue: _format(_clamp(_value - widget.step)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularIconButton(
            icon: Icons.remove,
            backgroundColor: backgroundColor,
            iconColor: iconColor,
            onTap: () => _changeBy(-widget.step),
          ),
          const SizedBox(width: 1),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _format(_value),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 14.0,
                fontWeight: _value > 0 ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 1),
          CircularIconButton(
            icon: Icons.add,
            backgroundColor: _value > 0 ? activeButtonColor : backgroundColor,
            iconColor: _value > 0 ? activeIconColor : iconColor,
            onTap: () => _changeBy(widget.step),
          ),
        ],
      ),
    );
  }
}

class CircularIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color iconColor;
  final IconData icon;
  final double size;

  const CircularIconButton({
    super.key,
    required this.onTap,
    required this.backgroundColor,
    required this.iconColor,
    required this.icon,
    this.size = 14,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: Material(
        color: backgroundColor,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: Icon(icon, color: iconColor, size: size),
          ),
        ),
      ),
    );
  }
}
