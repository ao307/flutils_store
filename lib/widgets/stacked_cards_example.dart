import 'package:flutter/material.dart';

import 'stacked_cards/stacked_cards.dart';

/// Runs the example by itself.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _iris),
    darkTheme: ThemeData(colorSchemeSeed: _iris, brightness: Brightness.dark),
    home: const StackedCardsExample(),
  ),
);

const _iris = Color(0xFF6C5CF6);
const _ocean = Color(0xFF0A6C8E);
const _rose = Color(0xFFC42B64);
const _night = Color(0xFF2B3042);
const _onColor = Color(0xFFFFFFFF);

/// The page of the video: a wallet whose balance follows the card in front, and
/// a quiz made with the same pile, to show that any card goes in it.
class StackedCardsExample extends StatefulWidget {
  /// Creates the page.
  const StackedCardsExample({super.key});

  @override
  State<StackedCardsExample> createState() => _StackedCardsExampleState();
}

class _StackedCardsExampleState extends State<StackedCardsExample> {
  late bool _quiz;

  @override
  void initState() {
    super.initState();
    _quiz = false;
  }

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              // A card on its way out is drawn over the edges of the page.
              clipBehavior: Clip.none,
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Center(
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: false, label: Text(words.wallet)),
                      ButtonSegment(value: true, label: Text(words.quiz)),
                    ],
                    selected: {_quiz},
                    onSelectionChanged: (chosen) =>
                        setState(() => _quiz = chosen.single),
                  ),
                ),
                const SizedBox(height: 24),
                if (_quiz) _Quiz(words: words) else _Wallet(words: words),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// The wallet ----------------------------------------------------------------

class _Wallet extends StatefulWidget {
  const _Wallet({required this.words});

  final _Words words;

  @override
  State<_Wallet> createState() => _WalletState();
}

class _WalletState extends State<_Wallet> {
  late int _front;

  @override
  void initState() {
    super.initState();
    _front = 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final words = widget.words;
    final account = words.accounts[_front];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          words.balance,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...previous, ?current],
          ),
          child: Text(
            account.balance,
            key: ValueKey(_front),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 24),
        StackedCards.children(
          onChanged: (index) => setState(() => _front = index ?? 0),
          children: [
            for (final account in words.accounts)
              StackedBankCard(
                bank: account.name,
                number: '••••  ••••  ${account.digits}',
                holder: words.holder,
                expiry: '08/29',
                color: account.color,
              ),
          ],
        ),
        const SizedBox(height: 28),
        Text(
          words.latest,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          child: Column(
            key: ValueKey(_front),
            children: [
              for (final payment in account.payments)
                _PaymentRow(payment: payment, color: account.color),
            ],
          ),
        ),
      ],
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment, required this.color});

  final _Payment payment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(payment.icon, size: 22, color: _onColor),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              payment.name,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            payment.amount,
            // A minus sign stays before its number in every language.
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// The quiz ------------------------------------------------------------------

class _Quiz extends StatefulWidget {
  const _Quiz({required this.words});

  final _Words words;

  @override
  State<_Quiz> createState() => _QuizState();
}

class _QuizState extends State<_Quiz> {
  late final StackedCardsController _cards;

  static const _colors = [_rose, _ocean, _iris, _night];

  @override
  void initState() {
    super.initState();
    _cards = StackedCardsController();
  }

  @override
  void dispose() {
    _cards.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.words;
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          words.quizHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        StackedCards(
          controller: _cards,
          itemCount: words.questions.length,
          style: const StackedCardsStyle(peek: Offset(0, 18), fanStep: 0.035),
          overlayBuilder: (context, direction, progress) => _Answer(
            knows: direction == AxisDirection.right,
            progress: progress,
          ),
          itemBuilder: (context, index) => _Question(
            text: words.questions[index],
            number: index + 1,
            color: _colors[index % _colors.length],
          ),
        ),
        const SizedBox(height: 36),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          // The buttons sit on the side the card leaves to, in every language.
          textDirection: TextDirection.ltr,
          children: [
            IconButton.filledTonal(
              tooltip: words.no,
              padding: const EdgeInsets.all(18),
              onPressed: () => _cards.swipe(AxisDirection.left),
              icon: const Icon(Icons.close_rounded),
            ),
            const SizedBox(width: 18),
            IconButton.outlined(
              tooltip: words.undo,
              onPressed: _cards.undo,
              icon: const Icon(Icons.replay_rounded),
            ),
            const SizedBox(width: 18),
            IconButton.filledTonal(
              tooltip: words.yes,
              padding: const EdgeInsets.all(18),
              onPressed: () => _cards.swipe(AxisDirection.right),
              icon: const Icon(Icons.check_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({
    required this.text,
    required this.number,
    required this.color,
  });

  final String text;
  final int number;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(32),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 340),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$number',
                style: style.displayLarge?.copyWith(
                  color: _onColor.withValues(alpha: 0.35),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                text,
                style: style.headlineMedium?.copyWith(
                  color: _onColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tick or the cross that grows as the card is dragged.
class _Answer extends StatelessWidget {
  const _Answer({required this.knows, required this.progress});

  final bool knows;
  final double progress;

  @override
  Widget build(BuildContext context) => Center(
    child: Opacity(
      opacity: progress,
      child: Transform.scale(
        scale: 0.6 + progress * 0.4,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: _onColor,
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Icon(
              knows ? Icons.check_rounded : Icons.close_rounded,
              size: 52,
              color: _night,
            ),
          ),
        ),
      ),
    ),
  );
}

// The words -----------------------------------------------------------------

typedef _Payment = ({IconData icon, String name, String amount});
typedef _Account = ({
  String name,
  String digits,
  String balance,
  Color color,
  List<_Payment> payments,
});

/// The words of the page, in the direction it is read.
class _Words {
  const _Words({
    required this.wallet,
    required this.quiz,
    required this.balance,
    required this.holder,
    required this.latest,
    required this.accounts,
    required this.quizHint,
    required this.yes,
    required this.no,
    required this.undo,
    required this.questions,
  });

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  final String wallet;
  final String quiz;
  final String balance;
  final String holder;
  final String latest;
  final List<_Account> accounts;
  final String quizHint;
  final String yes;
  final String no;
  final String undo;
  final List<String> questions;

  static const _english = _Words(
    wallet: 'Bank cards',
    quiz: 'Any card',
    balance: 'Balance',
    holder: 'Sara Ali',
    latest: 'Latest',
    accounts: [
      (
        name: 'Everyday',
        digits: '4821',
        balance: r'$2,480.50',
        color: _iris,
        payments: [
          (icon: Icons.local_cafe_rounded, name: 'Coffee', amount: r'-$4.20'),
          (
            icon: Icons.shopping_basket_rounded,
            name: 'Groceries',
            amount: r'-$38.75',
          ),
        ],
      ),
      (
        name: 'Travel',
        digits: '1097',
        balance: r'$960.00',
        color: _ocean,
        payments: [
          (icon: Icons.flight_rounded, name: 'Flight', amount: r'-$214.00'),
          (icon: Icons.hotel_rounded, name: 'Hotel', amount: r'-$120.00'),
        ],
      ),
      (
        name: 'Savings',
        digits: '3350',
        balance: r'$12,300.00',
        color: _rose,
        payments: [
          (icon: Icons.savings_rounded, name: 'Saved', amount: r'+$300.00'),
          (icon: Icons.percent_rounded, name: 'Interest', amount: r'+$18.40'),
        ],
      ),
      (
        name: 'Shopping',
        digits: '7264',
        balance: r'$415.90',
        color: _night,
        payments: [
          (icon: Icons.checkroom_rounded, name: 'Clothes', amount: r'-$64.00'),
          (icon: Icons.menu_book_rounded, name: 'Books', amount: r'-$22.50'),
        ],
      ),
    ],
    quizHint: 'Swipe right if you know it, left if you do not',
    yes: 'I know it',
    no: 'I do not',
    undo: 'Bring it back',
    questions: [
      'What is the capital of Japan?',
      'Which planet has the most moons?',
      'Who painted The Starry Night?',
      'How many hearts has an octopus?',
    ],
  );

  static const _arabic = _Words(
    wallet: 'كروت بنكية',
    quiz: 'أي كروت',
    balance: 'الرصيد',
    holder: 'سارة علي',
    latest: 'آخر العمليات',
    accounts: [
      (
        name: 'الحساب اليومي',
        digits: '4821',
        balance: r'$2,480.50',
        color: _iris,
        payments: [
          (icon: Icons.local_cafe_rounded, name: 'قهوة', amount: r'-$4.20'),
          (
            icon: Icons.shopping_basket_rounded,
            name: 'بقالة',
            amount: r'-$38.75',
          ),
        ],
      ),
      (
        name: 'السفر',
        digits: '1097',
        balance: r'$960.00',
        color: _ocean,
        payments: [
          (
            icon: Icons.flight_rounded,
            name: 'تذكرة طيران',
            amount: r'-$214.00',
          ),
          (icon: Icons.hotel_rounded, name: 'فندق', amount: r'-$120.00'),
        ],
      ),
      (
        name: 'الادخار',
        digits: '3350',
        balance: r'$12,300.00',
        color: _rose,
        payments: [
          (icon: Icons.savings_rounded, name: 'ادخار', amount: r'+$300.00'),
          (icon: Icons.percent_rounded, name: 'أرباح', amount: r'+$18.40'),
        ],
      ),
      (
        name: 'التسوق',
        digits: '7264',
        balance: r'$415.90',
        color: _night,
        payments: [
          (icon: Icons.checkroom_rounded, name: 'ملابس', amount: r'-$64.00'),
          (icon: Icons.menu_book_rounded, name: 'كتب', amount: r'-$22.50'),
        ],
      ),
    ],
    quizHint: 'اسحب يمينًا إن كنت تعرف، ويسارًا إن كنت لا تعرف',
    yes: 'أعرفها',
    no: 'لا أعرفها',
    undo: 'إرجاع الكارت',
    questions: [
      'ما عاصمة اليابان؟',
      'أي كوكب له أكبر عدد من الأقمار؟',
      'من رسم لوحة ليلة النجوم؟',
      'كم قلبًا للأخطبوط؟',
    ],
  );
}
