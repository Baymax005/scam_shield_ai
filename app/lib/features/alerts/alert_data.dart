import 'package:flutter/material.dart';

import '../../core/theme/ui.dart';

/// Baseline scam alert patterns bundled with the app and extended by community reports via AlertStore.
class ScamAlert {
  final String title;
  final String category;
  final String severity; // 'High' or 'Medium'
  final String summary;
  final String howItWorks;
  final List<String> redFlags;
  final List<String> whatToDo;
  final int reports;
  final String when;
  final IconData icon;
  final bool isCommunity;
  final String? author;
  final String? id;
  final String? customType;

  const ScamAlert({
    required this.title,
    required this.category,
    required this.severity,
    required this.summary,
    required this.howItWorks,
    required this.redFlags,
    required this.whatToDo,
    required this.reports,
    required this.when,
    required this.icon,
    this.isCommunity = false,
    this.author,
    this.id,
    this.customType,
  });

  Color get color => severity == 'High' ? UI.danger : UI.warn;
}

const alertCategories = [
  'All',
  'Wallet',
  'Delivery',
  'Prize',
  'Jobs',
  'Banking',
  'Other',
];

const scamAlerts = <ScamAlert>[
  ScamAlert(
    title: 'Fake "account will be blocked" wallet alert',
    category: 'Wallet',
    severity: 'High',
    summary:
        'Messages claim your mobile wallet will be blocked unless you '
        'reply with your PIN and ID number.',
    howItWorks:
        'Scammers send a message that looks like it comes from your '
        'wallet provider. When you reply with your PIN, they empty your '
        'account within minutes.',
    redFlags: [
      'Asks for your PIN or ID number',
      'Threatens to block your account in a few hours',
      'Sent from a normal mobile number',
    ],
    whatToDo: [
      'Do not reply or tap any link',
      'Open the official app or call the official helpline',
      'Block and report the number',
    ],
    reports: 128,
    when: '2 days ago',
    icon: Icons.account_balance_wallet,
  ),
  ScamAlert(
    title: 'Fake relief payment approval',
    category: 'Prize',
    severity: 'High',
    summary:
        'You are told a government relief payment was approved for your '
        'ID and you must call a number to claim it.',
    howItWorks:
        'The caller collects your ID and personal details, then asks '
        'you to send a "release fee" or share an OTP.',
    redFlags: [
      'Unexpected "approval" you never applied for',
      'Asks you to call a private number',
      'Requests a fee or OTP to release money',
    ],
    whatToDo: [
      'Check only through the official program website or helpline',
      'Never share OTPs or pay fees to receive money',
      'Warn family members who may receive the same message',
    ],
    reports: 94,
    when: '3 days ago',
    icon: Icons.card_giftcard,
  ),
  ScamAlert(
    title: 'Parcel on hold link',
    category: 'Delivery',
    severity: 'Medium',
    summary:
        'A courier message says your parcel could not be delivered and '
        'asks you to update your address on a strange website.',
    howItWorks:
        'The link opens a look-alike page that steals your card or '
        'wallet details when you pay a small "redelivery fee".',
    redFlags: [
      'Link ends in .xyz, .top or similar',
      'Small fee to release a parcel you do not remember',
      '12 or 24 hour deadline',
    ],
    whatToDo: [
      'Type the courier\'s official website yourself',
      'Check the tracking number in the official app',
      'Never enter card details from a message link',
    ],
    reports: 61,
    when: '5 days ago',
    icon: Icons.local_shipping,
  ),
  ScamAlert(
    title: 'Job offer with registration fee',
    category: 'Jobs',
    severity: 'High',
    summary:
        'A "recruiter" offers an easy remote job but asks for a '
        'registration or training fee first.',
    howItWorks:
        'After you pay, the "company" disappears or asks for more '
        'money for equipment and verification.',
    redFlags: [
      'Job offered without any interview',
      'Fee required before you start',
      'Contact only through WhatsApp or a free email address',
    ],
    whatToDo: [
      'Search the company on its official website',
      'Never pay to get a job',
      'Report the profile to the platform',
    ],
    reports: 47,
    when: '1 week ago',
    icon: Icons.work_outline,
  ),
  ScamAlert(
    title: 'Bank reward: share your OTP',
    category: 'Banking',
    severity: 'High',
    summary:
        'A message says a bank reward is ready and asks you to share '
        'the 6-digit code you just received.',
    howItWorks:
        'The code is a real one-time password for a transaction the '
        'scammer is making. Sharing it approves the payment.',
    redFlags: [
      'Reward you never asked for',
      'Asks you to read out or send an OTP',
      'Pressure to act immediately',
    ],
    whatToDo: [
      'Never share an OTP with anyone, ever',
      'Call the number on the back of your card',
      'Change your PIN if you already shared a code',
    ],
    reports: 83,
    when: '1 week ago',
    icon: Icons.password,
  ),
  ScamAlert(
    title: 'Lottery or lucky draw win',
    category: 'Prize',
    severity: 'Medium',
    summary:
        'You "won" a large amount in a draw you never entered, but must '
        'pay taxes or charges first.',
    howItWorks:
        'The prize does not exist. The goal is to collect the '
        'processing fee and your personal details.',
    redFlags: [
      'You never entered the draw',
      'Fee or tax required to receive the prize',
      'Poor spelling and big promises',
    ],
    whatToDo: [
      'Ignore and delete the message',
      'Never pay money to receive money',
      'Run it through ScamShield if you are unsure',
    ],
    reports: 39,
    when: '2 weeks ago',
    icon: Icons.emoji_events,
  ),
];
