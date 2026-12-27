import 'package:flutter/material.dart';

import 'slide_to_confirm/slide_to_confirm.dart';

/// Runs the example by itself.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _coral),
    darkTheme: ThemeData(colorSchemeSeed: _coral, brightness: Brightness.dark),
    home: const SlideToConfirmExample(),
  ),
);

const _coral = Color(0xFFFF6B3D);
const _peach = Color(0xFFFFB27A);
const _plum = Color(0xFF7A2E5D);

/// The page of the video: a checkout that is closed by a slide.
///
/// Pay with the card and it goes through; pay with the wallet, which has too
/// little in it, and the button shakes and comes back.
class SlideToConfirmExample extends StatefulWidget {
  /// Creates the page.
  const SlideToConfirmExample({super.key});

  @override
  State<SlideToConfirmExample> createState() => _SlideToConfirmExampleState();
}

enum _Payment { card, wallet }

class _SlideToConfirmExampleState extends State<SlideToConfirmExample> {
  late _Payment _payment;
  late bool _declined;

  Future<void> _pay() async {
    // What was chosen when it was slid, whatever is tapped meanwhile.
    final payment = _payment;
    setState(() => _declined = false);
    // Your server goes here.
    await Future<void>.delayed(const Duration(milliseconds: 1700));
    if (payment == _Payment.wallet) throw Exception('Not enough money');
  }

  @override
  void initState() {
    super.initState();
    _payment = _Payment.card;
    _declined = false;
  }

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    children: [
                      _Product(words: words),
                      const SizedBox(height: 24),
                      _SectionTitle(words.payWith),
                      const SizedBox(height: 12),
                      _PaymentOption(
                        icon: Icons.credit_card_rounded,
                        title: words.card,
                        detail: '•••• 4821',
                        selected: _payment == _Payment.card,
                        onTap: () => _choose(_Payment.card),
                      ),
                      const SizedBox(height: 10),
                      _PaymentOption(
                        icon: Icons.account_balance_wallet_rounded,
                        title: words.wallet,
                        detail: words.walletBalance,
                        selected: _payment == _Payment.wallet,
                        warning: _declined,
                        onTap: () => _choose(_Payment.wallet),
                      ),
                    ],
                  ),
                ),
                _PayPanel(
                  words: words,
                  message: _declined ? words.declined : null,
                  child: SlideToConfirm(
                    label: Text(words.slide),
                    successLabel: Text(words.paid),
                    loadingSemanticLabel: words.paying,
                    resetAfter: const Duration(seconds: 3),
                    style: SlideToConfirmStyle(
                      trackColor: colors.onSurface,
                      foregroundColor: colors.surface,
                      thumbColor: _coral,
                      thumbIconColor: const Color(0xFF2A0D02),
                      thumbSize: 56,
                    ),
                    onConfirmed: _pay,
                    onFailed: (_, _) => setState(() => _declined = true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _choose(_Payment payment) => setState(() {
    _payment = payment;
    _declined = false;
  });
}

/// The words of the page, in the direction it is read.
class _Words {
  const _Words({
    required this.name,
    required this.kind,
    required this.payWith,
    required this.card,
    required this.wallet,
    required this.walletBalance,
    required this.total,
    required this.delivery,
    required this.declined,
    required this.slide,
    required this.paying,
    required this.paid,
  });

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  final String name;
  final String kind;
  final String payWith;
  final String card;
  final String wallet;
  final String walletBalance;
  final String total;
  final String delivery;
  final String declined;
  final String slide;
  final String paying;
  final String paid;

  static const _english = _Words(
    name: 'Studio headphones',
    kind: 'Wireless · Sunset orange',
    payWith: 'Pay with',
    card: 'Bank card',
    wallet: 'Wallet',
    walletBalance: r'$12 left',
    total: 'Total',
    delivery: 'Free delivery tomorrow',
    declined: 'Not enough in your wallet. Try your card.',
    slide: 'Slide to pay',
    paying: 'Paying',
    paid: 'Paid. Thank you!',
  );

  static const _arabic = _Words(
    name: 'سماعة الاستوديو',
    kind: 'لاسلكية · برتقالي الغروب',
    payWith: 'ادفع بواسطة',
    card: 'بطاقة بنكية',
    wallet: 'المحفظة',
    walletBalance: 'الرصيد \u2066\$12\u2069',
    total: 'الإجمالي',
    delivery: 'توصيل مجاني غدًا',
    declined: 'رصيد المحفظة لا يكفي، جرّب البطاقة.',
    slide: 'اسحب للدفع',
    paying: 'جارٍ الدفع',
    paid: 'تم الدفع، شكرًا لك!',
  );
}

class _Product extends StatelessWidget {
  const _Product({required this.words});

  final _Words words;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const onPicture = Color(0xFFFFFFFF);
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _SunsetPainter())),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Icon(
                      Icons.headphones_rounded,
                      size: 148,
                      color: onPicture,
                    ),
                  ),
                ),
                Text(
                  words.name,
                  style: text.headlineSmall?.copyWith(
                    color: onPicture,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  words.kind,
                  style: text.bodyMedium?.copyWith(color: onPicture),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A low sun behind the product, darker where the name is.
class _SunsetPainter extends CustomPainter {
  const _SunsetPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_peach, _coral, _plum],
          stops: [0, 0.45, 1],
        ).createShader(box),
    );
    final sun = Offset(size.width / 2, size.height * 0.38);
    for (var ring = 3; ring >= 0; ring--) {
      canvas.drawCircle(
        sun,
        size.height * (0.24 + ring * 0.12),
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.09),
      );
    }
  }

  @override
  bool shouldRepaint(_SunsetPainter old) => false;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
  );
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.icon,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
    this.warning = false,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool selected;
  final bool warning;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final corners = BorderRadius.circular(20);
    final line = warning
        ? colors.error
        : selected
        ? colors.onSurface
        : colors.outlineVariant;
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: corners,
          border: Border.all(color: line, width: selected ? 1.6 : 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: corners,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(icon, color: colors.onSurface),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: warning ? colors.error : colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      key: ValueKey(selected),
                      size: 22,
                      color: selected ? colors.onSurface : colors.outline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What is always in reach: the total, and the slide.
class _PayPanel extends StatelessWidget {
  const _PayPanel({
    required this.words,
    required this.message,
    required this.child,
  });

  final _Words words;
  final String? message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final message = this.message;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      words.total,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Text(
                        message ?? words.delivery,
                        key: ValueKey(message),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: message == null
                              ? colors.onSurfaceVariant
                              : colors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                r'$249',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
