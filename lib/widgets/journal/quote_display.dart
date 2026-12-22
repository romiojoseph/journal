import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../services/quote_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class QuoteDisplay extends StatefulWidget {
  final String mood;

  const QuoteDisplay({super.key, this.mood = 'happy'});

  @override
  State<QuoteDisplay> createState() => _QuoteDisplayState();
}

class _QuoteDisplayState extends State<QuoteDisplay> {
  QuoteItem? _quote;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadQuote();
  }

  @override
  void didUpdateWidget(covariant QuoteDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _loadQuote();
    }
  }

  Future<void> _loadQuote() async {
    final quote = await QuoteService.instance.getRandomQuote(widget.mood);
    if (mounted) {
      setState(() {
        _quote = quote;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.neutral9),
            ),
          ),
        ),
      );
    }

    if (_quote == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.neutral2, AppColors.neutral4],
        ),
        shape: const ContinuousRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(32)),
          side: BorderSide(color: AppColors.neutral5, width: 2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const PhosphorIcon(
            PhosphorIconsFill.quotes,
            size: 36,
            color: AppColors.primary9,
          ),
          const SizedBox(height: AppSpacing.md),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Text(
              '"${_quote!.quote}"',
              textAlign: TextAlign.center,
              style: AppTypography.heading6.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.neutral12,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '— ${_quote!.author}',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: AppColors.neutral10.withValues(alpha: 0.8),
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
