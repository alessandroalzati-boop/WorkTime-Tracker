
import 'package:flutter/material.dart';

const Color appGreen = Color(0xFF397A65);
const Color appText = Color(0xFF26332D);
const Color appBackground = Color(0xFFF5F7F6);
const Color appGrey = Color(0xFF89948F);

// HEADER PRINCIPALE
class AppHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? action;

  const AppHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? Colors.white
                      : const Color(0xFF26332D),
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? Colors.white70
                      : const Color(0xFF58665F),
                ),
              ),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

// TITOLI DELLE SEZIONI
class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  const SectionTitle({
    super.key,
    required this.title,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark
                  ? Colors.white
                  : const Color(0xFF26332D),
            ),
          ),
        ),
        if (actionText != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              actionText!,
              style: TextStyle(
                color: isDark
                    ? const Color(0xFF65C99A)
                    : appGreen,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

// STATO VUOTO
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark
        ? const Color(0xFF1B2933)
        : Colors.white;

    final primaryText = isDark
        ? Colors.white
        : const Color(0xFF26332D);

    final secondaryText = isDark
        ? Colors.white70
        : const Color(0xFF58665F);

    final accentColor = isDark
        ? const Color(0xFF65C99A)
        : appGreen;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? const Color(0xFF53616B)
              : const Color(0xFFE0E7E2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 42,
            color: accentColor,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: secondaryText,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
