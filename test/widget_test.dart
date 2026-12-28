import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yuttika_app/codes.dart';
import 'package:yuttika_app/laws.dart';
import 'package:yuttika_app/main.dart';

final _bundled = File('data/laws_feed.json').readAsStringSync();

Future<void> _pumpApp(WidgetTester tester, MockClient client) async {
  tester.view.physicalSize = const Size(360, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await http.runWithClient(() async {
    await tester.pumpWidget(const YuttikaApp());
    await tester.pumpAndSettle();
  }, () => client);
  // កម្មវិធីបើកលើផ្ទាំង «ក្រម» ចំណែកការសាកល្បងភាគច្រើនចាប់ផ្ដើមពីល្បែងសិក្សា
  expect(find.text('ក្រមធំៗរបស់កម្ពុជា'), findsOneWidget);
  await tester.tap(find.text('ល្បែងសិក្សា'));
  await tester.pumpAndSettle();
}

MockClient _offline() =>
    MockClient((_) async => throw const SocketException('offline'));

String _remoteFeed({required String updatedAt, required String question}) {
  final feed = jsonDecode(_bundled) as Map<String, dynamic>;
  final questions = feed['approved_questions'] as List;
  (questions.first as Map<String, dynamic>)['question'] = question;
  feed['updated_at'] = updatedAt;
  feed['feed_version'] = 'remote';
  return jsonEncode(feed);
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Battambang');
    for (final weight in ['Regular', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Battambang-$weight.ttf'));
    }
    await font.load();
  });
  setUp(() {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('plays the whole quiz offline and saves the best score', (
    tester,
  ) async {
    await _pumpApp(tester, _offline());
    final questions = LawFeed.parse(_bundled).questions;
    final total = questions.length;
    for (final q in questions) {
      await tester.tap(find.text(q.options[q.answerIndex]));
      await tester.pumpAndSettle();
      expect(find.text('ត្រឹមត្រូវ!'), findsOneWidget);
      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();
    }
    expect(find.text('អ្នកឆ្លើយត្រូវ $total / $total ករណី។'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('yuttika_best_score'), total);
  });

  testWidgets('a wrong answer does not score', (tester) async {
    await _pumpApp(tester, _offline());
    final q = LawFeed.parse(_bundled).questions.first;
    await tester.tap(find.text(q.options[0]));
    await tester.pumpAndSettle();
    expect(find.text('មិនទាន់ត្រឹមត្រូវទេ'), findsOneWidget);
    expect(find.textContaining('ពិន្ទុ៖ 0'), findsOneWidget);
  });

  testWidgets('applies and caches a newer remote feed', (tester) async {
    final body = _remoteFeed(
      updatedAt: '2099-01-01T00:00:00Z',
      question: 'ថ្មី',
    );
    await _pumpApp(
      tester,
      MockClient((_) async => http.Response.bytes(utf8.encode(body), 200)),
    );
    expect(find.text('ថ្មី'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('yuttika_cached_feed'), body);
  });

  testWidgets('a broken remote feed keeps the bundled questions', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      MockClient((_) async => http.Response('{"approved_questions": []}', 200)),
    );
    final q = LawFeed.parse(_bundled).questions.first;
    expect(find.text(q.question), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('yuttika_cached_feed'), isNull);
  });

  testWidgets('bundled data beats an older cache', (tester) async {
    SharedPreferences.setMockInitialValues({
      'yuttika_cached_feed': _remoteFeed(
        updatedAt: '2020-01-01T00:00:00Z',
        question: 'ចាស់',
      ),
    });
    await _pumpApp(tester, _offline());
    expect(find.text('ចាស់'), findsNothing);
  });

  testWidgets('searches amendments', (tester) async {
    await _pumpApp(tester, _offline());
    await tester.tap(find.text('វិសោធនកម្ម'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'មេធាវី');
    await tester.pumpAndSettle();
    expect(find.text('មុនវិសោធនកម្ម'), findsOneWidget);
  });

  for (final info in [...kCodes, ...kLaws]) {
    test('${info.id} has every article once, in order, with text', () {
      final code = LawCode.parse(File(info.asset).readAsStringSync());
      final numbers = [
        for (final a in code.articles)
          if (!a.number.contains(' ')) a.number,
      ];
      expect(numbers, [
        for (var n = 1; n <= info.articleCount; n++) normalizeKhmer('$n'),
      ]);
      for (final a in code.articles) {
        // ក្រៅពីក្រម ច្បាប់ភាគច្រើនគ្មានចំណងជើងមាត្រា
        if (info.folder == 'codes') {
          expect(a.title, isNotEmpty, reason: a.heading);
        }
        expect(a.paragraphs, isNotEmpty, reason: a.heading);
        // អក្សរឡាតាំងដែលនៅសល់ មានន័យថាការបម្លែងពី Limon មិនពេញលេញ
        // (SDR ជាអក្សរកាត់ដែលមានក្នុងច្បាប់ធនាគារពិតៗ)
        final text = '${a.title} ${a.paragraphs.join(' ')}'.replaceAll(
          '(SDR)',
          '',
        );
        expect(text, isNot(matches('[A-Za-z]')), reason: a.heading);
      }
      expect(code.sections.first.start, 0);
      expect(code.sections.last.start, lessThan(code.articles.length));
    });
  }

  test('constitution carries the amendments', () {
    final code = LawCode.parse(File(kLaws.first.asset).readAsStringSync());
    CodeArticle article(String n) => code.articles[code.search(n).single];
    expect(article('33').paragraphs.last, contains('ការដកសញ្ជាតិខ្មែរ'));
    expect(article('125').paragraphs, hasLength(4));
    expect(article('150').paragraphs.first, contains('រៀបចំការបោះឆ្នោត'));
    expect(article('152').paragraphs.first, contains('ច្បាប់កំពូល'));
    expect(code.pathOf(151).single.label, 'ជំពូកទី ១៦ ថ្មី(ពីរ)');
  });

  test('law links are complete and unique', () {
    final links = LawLink.parseAll(
      File('data/laws/index.json').readAsStringSync(),
    );
    expect({for (final l in links) l.url}, hasLength(links.length));
    for (final l in links) {
      expect(Uri.parse(l.url).host, endsWith('.gov.kh'), reason: l.title);
      expect(l.title, isNot(matches('[a-z]')), reason: l.title);
      expect(l.year, matches(r'^[០-៩]{4}$'), reason: l.title);
      if (l.newer != null) expect(l.newer!.compareTo(l.year), greaterThan(0));
    }
  });

  test('copied text names the law and leaves no empty title', () {
    final code = LawCode.parse(File(kLaws.first.asset).readAsStringSync());
    final article = code.articles.firstWhere((a) => a.title.isEmpty);
    final lines = code.copyText(article).split('\n');
    expect(lines.first, '${code.title} ${article.heading}');
    expect(lines.length, article.paragraphs.length + 1);
  });

  test('every cover image exists and is used', () {
    final links = LawLink.parseAll(
      File('data/laws/index.json').readAsStringSync(),
    );
    expect(
      {
        for (final info in [...kCodes, ...kLaws]) '${info.cover}.jpg',
        for (final l in links)
          if (l.cover != null) '${l.cover}.jpg',
      },
      {
        for (final f in Directory('assets/covers').listSync())
          f.uri.pathSegments.last,
      },
    );
  });

  testWidgets('finds a law by name and opens its text', (tester) async {
    await _pumpApp(tester, _offline());
    await tester.runAsync(() async {
      await tester.tap(find.text('ច្បាប់'));
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'ជលផល');
    await tester.pumpAndSettle();
    expect(find.text('ច្បាប់ស្ដីពីជលផល'), findsWidgets);
    expect(find.textContaining('មានច្បាប់ថ្មីជាង'), findsWidgets);
    await tester.enterText(find.byType(TextField).last, 'រដ្ឋធម្មនុញ្ញនៃ');
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('រដ្ឋធម្មនុញ្ញនៃព្រះរាជាណាចក្រកម្ពុជា').first);
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('អំពីអធិបតេយ្យ'), findsOneWidget);
  });

  testWidgets('shows the codes as cards side by side', (tester) async {
    await _pumpApp(tester, _offline());
    await tester.tap(find.text('ក្រម'));
    await tester.pumpAndSettle();
    final cards = find.byType(LawCard);
    expect(cards, findsNWidgets(kCodes.length));
    expect(tester.getRect(cards.at(0)).top, tester.getRect(cards.at(1)).top);
    expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(1)));
    expect(tester.takeException(), isNull);
  });

  test('search accepts Latin digits and other spellings', () {
    final code = LawCode.parse(
      File('data/codes/penal.json').readAsStringSync(),
    );
    List<String> find(String q) => [
      for (final i in code.search(q)) code.articles[i].number,
    ];
    expect(find('437'), ['៤៣៧', '៤៣៧ ស្ទួន']);
    expect(find('មាត្រា ៣'), ['៣']);
    expect(find('ផ្ដន្ទាទោស'), isNotEmpty);
    expect(find('ផ្ដន្ទាទោស'), find('ផ្តន្ទា ទោស'));
    expect(find('  '), isEmpty);
  });

  testWidgets('opens a code, browses to an article and moves on', (
    tester,
  ) async {
    await _pumpApp(tester, _offline());
    await tester.tap(find.text('ក្រម'));
    await tester.pumpAndSettle();
    // ការអានឯកសារធំៗត្រូវការ async ពិត
    await tester.runAsync(() async {
      await tester.tap(find.text('ក្រមព្រហ្មទណ្ឌ').last);
      await tester.pump();
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
    expect(find.text('មាត្រា ១'), findsNothing);

    await tester.tap(find.text('គន្ថីទី ១៖ បទប្បញ្ញត្តិទូទៅ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('មាតិកាទី ១៖ ច្បាប់ព្រហ្មទណ្ឌ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ជំពូកទី ១៖ គោលការណ៍ទូទៅ'));
    await tester.pumpAndSettle();
    expect(find.text('មាត្រា ១'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '437');
    await tester.pumpAndSettle();
    expect(find.text('ឃើញ ២ មាត្រា'), findsOneWidget);
    await tester.tap(find.text('មាត្រា ៤៣៧'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('មាត្រាបន្ទាប់'));
    await tester.pumpAndSettle();
    expect(find.text('មាត្រា ៤៣៧ ស្ទួន'), findsOneWidget);
    expect(find.textContaining('នស/រកម/០២១៨/០០៣'), findsOneWidget);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await tester.tap(find.text('ចម្លងអត្ថបទ'));
    await tester.pumpAndSettle();
    expect(copied, contains('មាត្រា ៤៣៧ ស្ទួន'));
    expect(copied!.split('\n').length, greaterThan(1));
    expect(find.text('បានចម្លងមាត្រា ៤៣៧ ស្ទួន'), findsOneWidget);
  });
}
