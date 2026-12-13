import 'package:flutter_test/flutter_test.dart';
import 'package:scam_shield_ai/models/scan_result.dart';
import 'package:scam_shield_ai/services/local_analyzer.dart';

void main() {
  test('detects homograph characters in a domain', () {
    final result = LocalAnalyzer.analyze('http://gоogle.com');

    expect(
      result.flags,
      contains('Link uses look-alike non-standard characters (homograph)'),
    );
    expect(result.score, greaterThanOrEqualTo(34));
  });

  test('detects deceptive words in the registered domain', () {
    final result = LocalAnalyzer.analyze('http://account-update-login.net');

    expect(
      result.flags,
      contains(
        'Link asks for login, verification or similar on an unrecognized site',
      ),
    );
    expect(result.score, greaterThanOrEqualTo(34));
  });

  test('detects the misspelled brand example', () {
    final result = LocalAnalyzer.analyze('http://teuinet.com/wu');

    expect(
      result.flags,
      contains('Link looks like a misspelled version of a known brand'),
    );
    expect(result.score, greaterThanOrEqualTo(34));
  });

  test('detects an unencrypted connection', () {
    final result = LocalAnalyzer.analyze('http://secure-login-bank.com');

    expect(
      result.flags,
      contains('Link is not encrypted (http, not https)'),
    );
  });

  test('detects a shortener without requiring a trailing slash', () {
    final result = LocalAnalyzer.analyze('https://bit.ly');

    expect(result.flags, contains('Uses a shortened link'));
  });

  test('keeps the legitimate UK government domain safe', () {
    final result = LocalAnalyzer.analyze('https://www.gov.uk');

    expect(result.score, lessThan(34));
    expect(result.verdict, Verdict.safe);
  });

  test('detects a fake government payment lure', () {
    final result = LocalAnalyzer.analyze(
      'https://gov-uk-payment-fine-verify.com',
    );

    expect(
      result.flags,
      contains(
        'Imitates a government service with a payment or verification lure',
      ),
    );
    expect(result.score, greaterThanOrEqualTo(34));
  });

  test('detects a misspelled brand with deceptive domain words', () {
    final result = LocalAnalyzer.analyze('http://netfiix-account-update.com');

    expect(
      result.flags,
      contains('Link looks like a misspelled version of a known brand'),
    );
    expect(result.score, greaterThanOrEqualTo(34));
  });

  test('detects a brand name hidden before the real registered domain', () {
    final result = LocalAnalyzer.analyze(
      'https://microsoft.com.secure-login-update.net',
    );

    expect(result.flags, contains('Link imitates a well-known brand'));
    expect(result.score, greaterThanOrEqualTo(34));
  });

  test('keeps legitimate OTP warning safe', () {
    final result = LocalAnalyzer.analyze(
      'Your OTP is 482913. Do not share it with anyone.',
    );

    expect(result.score, lessThan(34));
    expect(result.verdict, Verdict.safe);
  });

  test('flags JazzCash MPIN scam as high-risk scam', () {
    final result = LocalAnalyzer.analyze(
      'JazzCash Alert: Your account will be blocked within 2 hours. '
      'Reply with your 4-digit MPIN and CNIC number.',
    );

    expect(result.verdict, Verdict.scam);
    expect(result.score, greaterThanOrEqualTo(67));
  });

  test('flags spoofed email headers offline', () {
    final result = LocalAnalyzer.analyze(
      'From: Support <help@paypal.com>\n'
      'Reply-To: <claims@mail-pay.xyz>\n'
      'Authentication-Results: spf=fail\n'
      'Subject: Account notice\n\n'
      'Please verify your account details at http://paypal-secure.top/login',
    );

    expect(result.score, greaterThanOrEqualTo(67));
    expect(result.verdict, Verdict.scam);
  });
}
