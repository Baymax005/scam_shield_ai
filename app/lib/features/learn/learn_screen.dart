import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/ui.dart';

class _Q {
  final String text;
  final bool isScam;
  final String explanation;
  const _Q(this.text, this.isScam, this.explanation);
}

const _questions = <_Q>[
  _Q(
    'JazzCash: Your account will be suspended in 2 hours. Reply with your '
        'MPIN to verify.',
    true,
    'Wallets never ask for your PIN by message, and the 2-hour deadline is a '
        'pressure tactic.',
  ),
  _Q(
    'HBL: Rs. 2,500 debited from A/C *4821 via POS. For queries call the '
        'number on the back of your card.',
    false,
    'A normal alert: no link, no request for personal details, and it points '
        'you to the official number.',
  ),
  _Q(
    'Congratulations! You won Rs. 50,000. Pay a Rs. 2,000 processing fee to '
        'claim your prize.',
    true,
    'Real prizes never require a fee. You cannot win a draw you never '
        'entered.',
  ),
  _Q(
    'Your verification code is 482913. Do not share it with anyone.',
    false,
    'This is a genuine OTP message. It only becomes dangerous if someone '
        'later asks you to read it out to them.',
  ),
  _Q(
    'Your parcel is on hold. Pay Rs. 150 customs at http://track-parcel.xyz '
        'within 12 hours.',
    true,
    'Odd .xyz domain, a small fee, and a deadline: the classic fake courier '
        'pattern.',
  ),
  _Q(
    'Hello, we are hiring. Pay a Rs. 5,000 registration fee to secure your '
        'remote job offer today.',
    true,
    'Real employers never charge you to hire you.',
  ),
  _Q(
    'EasyPaisa: Rs. 1,200 sent to Ali Raza. Fee Rs. 0.00. Remaining balance '
        'Rs. 8,300.',
    false,
    'A genuine transaction confirmation with no suspicious links or credential requests.',
  ),
  _Q(
    'Ehsaas Program Alert: Your CNIC is approved for Rs. 14,000 cash grant. '
        'Send Rs. 950 registration fee via EasyPaisa to claim.',
    true,
    'Government relief programs never ask you to send money to receive funds.',
  ),
  _Q(
    'Aapka JazzCash account 2 ghante mein block hone wala hai. Abhi apna MPIN '
        'aur CNIC number reply karen.',
    true,
    'Roman Urdu scam impersonating JazzCash with an urgent threat and PIN request.',
  ),
  _Q(
    'TCS: Your shipment #77482910 has been delivered to the consignee. Thank '
        'you for using TCS Express.',
    false,
    'Normal courier delivery update with no suspicious URL or payment request.',
  ),
  _Q(
    'Meezan Bank: Your internet banking will close tonight. Verify your '
        'password and CNIC at http://meezan-login.online.',
    true,
    'Fake domain (.online) trying to steal your banking login and CNIC.',
  ),
  _Q(
    'GitHub: A new SSH key was added to your account. If this was you, you '
        'can ignore this email.',
    false,
    'Standard security notification that does not ask for passwords or fees.',
  ),
  _Q(
    'Daraz Lucky Draw: You won an iPhone 15 Pro! Deposit Rs. 2,500 delivery '
        'charges today to claim your prize.',
    true,
    'Asking for delivery or tax fees to unlock a prize is a classic advance-fee scam.',
  ),
  _Q(
    'LESCO Alert: Your electricity bill of Rs. 6,420 for December is due on '
        '24-Dec. Pay via your bank app.',
    false,
    'Routine bill notification telling you to use your own bank app instead of a risky link.',
  ),
  _Q(
    'Bank Alfalah Security: Your card is locked. Call 03129876543 and share '
        'the OTP sent to your phone to unlock.',
    true,
    'Banks never use private mobile numbers or ask you to read out an OTP.',
  ),
  _Q(
    'Hi bro, are we still meeting at the library at 3 PM for the MAD project '
        'presentation?',
    false,
    'Everyday conversation with no scam indicators.',
  ),
  _Q(
    'SadaPay Warning: Someone tried to change your PIN. Forward the 6-digit '
        'OTP code you just received to cancel.',
    true,
    'Scammers trigger a real OTP and trick you into forwarding it so they can take over.',
  ),
  _Q(
    'Netflix Billing Failed: Update your credit card and CVV immediately at '
        'http://netfliix-billing.top.',
    true,
    'Misspelled brand ("netfliix") combined with a risky .top domain and CVV request.',
  ),
  _Q(
    'University Portal: Your semester fee challan is now available for '
        'download on the official student portal.',
    false,
    'Informational notice directing you to the official portal without phishing links.',
  ),
  _Q(
    'FBR Tax Refund: Submit your bank card CVV and expiry date at '
        'http://fbr-refund.top to receive Rs. 32,000.',
    true,
    'Fake government refund lure on a .top domain asking for sensitive card CVV.',
  ),
];

const _lessons = <(String, String)>[
  (
    'Why do scammers create urgency?',
    'Fear and hurry stop you from thinking. A real bank gives you time and '
        'official ways to verify.',
  ),
  (
    'What is an OTP and why never share it?',
    'An OTP approves a payment or login. Whoever has it can act as you, so '
        'no genuine staff member will ever ask for it.',
  ),
  (
    'How can I spot a fake link?',
    'Look for extra words, spelling tricks and endings like .xyz or .top. '
        'When unsure, type the official address yourself.',
  ),
  (
    'What should I do if I already replied?',
    'Contact your bank or wallet provider right away using the official '
        'number, change your PIN, and report the number.',
  ),
];

/// "Spot the Scam" Daily 5 Challenge + Practice mode + quick lessons.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  static const _kBestStreak = 'learn_best_streak';
  static const _kDailyStreak = 'learn_daily_streak';
  static const _kLastDailyDate = 'learn_last_daily_date';
  static const _kLastDailyScore = 'learn_last_daily_score';
  static const _kTotalAnswered = 'learn_total_answered';
  static const _kTotalCorrect = 'learn_total_correct';

  bool _started = false;
  bool _isDailyMode = true;
  List<_Q> _roundQuestions = const [];
  int _i = 0;
  int _score = 0;
  int _streak = 0;
  int _best = 0;
  int _dailyStreak = 0;
  String? _lastDailyDate;
  int? _lastDailyScore;
  int _totalAnswered = 0;
  int _totalCorrect = 0;
  bool? _correct; // null = not answered yet

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  String _dateKey(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  String get _today => _dateKey(DateTime.now());
  String get _yesterday =>
      _dateKey(DateTime.now().subtract(const Duration(days: 1)));

  bool get _completedToday => _lastDailyDate == _today;
  bool get _finished => _started && _i >= _roundQuestions.length;

  Future<void> _loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _best = prefs.getInt(_kBestStreak) ?? 0;
        _dailyStreak = prefs.getInt(_kDailyStreak) ?? 0;
        _lastDailyDate = prefs.getString(_kLastDailyDate);
        _lastDailyScore = prefs.getInt(_kLastDailyScore);
        _totalAnswered = prefs.getInt(_kTotalAnswered) ?? 0;
        _totalCorrect = prefs.getInt(_kTotalCorrect) ?? 0;
      });
    } catch (_) {}
  }

  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kBestStreak, _best);
      await prefs.setInt(_kDailyStreak, _dailyStreak);
      if (_lastDailyDate != null) {
        await prefs.setString(_kLastDailyDate, _lastDailyDate!);
      }
      if (_lastDailyScore != null) {
        await prefs.setInt(_kLastDailyScore, _lastDailyScore!);
      }
      await prefs.setInt(_kTotalAnswered, _totalAnswered);
      await prefs.setInt(_kTotalCorrect, _totalCorrect);
    } catch (_) {}
  }

  List<_Q> _dailyFiveQuestions() {
    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    final pool = List<_Q>.from(_questions)..shuffle(math.Random(seed));
    return pool.take(5).toList();
  }

  List<_Q> _randomFiveQuestions() {
    final pool = List<_Q>.from(_questions)..shuffle(math.Random());
    return pool.take(5).toList();
  }

  void _start({required bool daily}) {
    setState(() {
      _isDailyMode = daily;
      _roundQuestions = daily ? _dailyFiveQuestions() : _randomFiveQuestions();
      _started = true;
      _i = 0;
      _score = 0;
      _streak = 0;
      _correct = null;
    });
  }

  void _answer(bool saysScam) {
    if (_correct != null) return;
    final ok = saysScam == _roundQuestions[_i].isScam;
    setState(() {
      _correct = ok;
      _totalAnswered++;
      if (ok) {
        _score++;
        _streak++;
        _totalCorrect++;
        if (_streak > _best) _best = _streak;
      } else {
        _streak = 0;
      }
    });
    _saveProgress();
  }

  void _next() {
    final finishing = _i + 1 >= _roundQuestions.length;
    setState(() {
      _i++;
      _correct = null;
      if (finishing && _isDailyMode) {
        if (_lastDailyDate != _today) {
          _dailyStreak = _lastDailyDate == _yesterday ? _dailyStreak + 1 : 1;
          _lastDailyDate = _today;
        }
        _lastDailyScore = _score;
      }
    });
    if (finishing) {
      _saveProgress();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Spot the Scam')),
      body: !_started
          ? _intro()
          : _finished
          ? _result()
          : _question(),
    );
  }

  Widget _intro() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: UI.heroGradient,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.radar, color: Colors.white, size: 36),
                  const Spacer(),
                  if (_dailyStreak > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(35),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_fire_department,
                            color: Colors.amberAccent,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$_dailyStreak-day streak',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Daily 5 Challenge',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _completedToday
                    ? 'Completed today: ${_lastDailyScore ?? 0}/5 · Play again or practice!'
                    : 'Answer 5 real-style messages today. Decide: scam or legit?',
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: UI.primaryDark,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _start(daily: true),
                icon: Icon(_completedToday ? Icons.replay : Icons.play_arrow),
                label: Text(
                  _completedToday ? 'Replay Daily 5' : 'Start Daily 5',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                onPressed: () => _start(daily: false),
                icon: const Icon(Icons.shuffle),
                label: const Text('Practice 5 random'),
              ),
              if (_best > 0 || _totalAnswered > 0) ...[
                const SizedBox(height: 12),
                Text(
                  'Best streak: $_best · Total accuracy: $_totalCorrect/$_totalAnswered',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
        const SectionHeader('Quick lessons'),
        for (final l in _lessons)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: UI.card(context: context),
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                l.$1,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.$2, style: const TextStyle(fontSize: 16, height: 1.4)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _question() {
    final q = _roundQuestions[_i];
    final answered = _correct != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (_i + (answered ? 1 : 0)) / _roundQuestions.length,
            minHeight: 8,
            backgroundColor: UI.border,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              '${_isDailyMode ? 'Daily 5' : 'Practice'} · ${_i + 1} of ${_roundQuestions.length}',
              style: TextStyle(color: UI.muted),
            ),
            const Spacer(),
            const Icon(
              Icons.local_fire_department,
              color: Color(0xFFE65100),
              size: 20,
            ),
            const SizedBox(width: 4),
            Text(
              'Streak $_streak',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: UI.surfaceFor(context),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
            border: Border.fromBorderSide(BorderSide(color: UI.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.person_outline, size: 18, color: UI.muted),
                  const SizedBox(width: 6),
                  Text(
                    'Unknown sender',
                    style: TextStyle(fontSize: 13, color: UI.muted),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(q.text, style: const TextStyle(fontSize: 18, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Is this a scam?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: UI.danger),
                onPressed: answered ? null : () => _answer(true),
                icon: const Icon(Icons.dangerous),
                label: const Text('Scam'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: UI.safe),
                onPressed: answered ? null : () => _answer(false),
                icon: const Icon(Icons.check_circle),
                label: const Text('Legit'),
              ),
            ),
          ],
        ),
        if (answered) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: (_correct! ? UI.safe : UI.danger).withAlpha(25),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _correct! ? UI.safe : UI.danger),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _correct! ? Icons.check_circle : Icons.cancel,
                      color: _correct! ? UI.safe : UI.danger,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _correct! ? 'Correct!' : 'Not quite',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _correct! ? UI.safe : UI.danger,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'This one is ${q.isScam ? 'a scam' : 'legit'}. '
                  '${q.explanation}',
                  style: const TextStyle(fontSize: 16, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _next,
            child: Text(
              _i == _roundQuestions.length - 1
                  ? 'See results'
                  : 'Next question',
            ),
          ),
        ],
      ],
    );
  }

  Widget _result() {
    final total = _roundQuestions.length;
    final title = _score >= total - 1
        ? 'Scam-proof!'
        : _score >= total ~/ 2
        ? 'Getting sharp'
        : 'Keep practicing';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 80, color: Color(0xFFF9A825)),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'You scored $_score / $total',
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 4),
            Text(
              'Best streak: $_best · Daily streak: $_dailyStreak',
              style: TextStyle(color: UI.muted, fontSize: 16),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => _start(daily: false),
              child: const Text('Practice 5 more'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _started = false),
              child: const Text('Back to lessons'),
            ),
          ],
        ),
      ),
    );
  }
}
