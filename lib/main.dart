import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'codes.dart';
import 'laws.dart';
import 'theme.dart';

// តំណទៅឯកសារ data/laws_feed.json។ Repository ត្រូវតែជាសាធារណៈ (Public)។
// អាចប្ដូរពេល build៖ --dart-define=FEED_URL=https://...
const String kRemoteFeedUrl = String.fromEnvironment(
  'FEED_URL',
  defaultValue: 'https://raw.githubusercontent.com/Horl2025/yuttika_app/main/data/laws_feed.json',
);

// ឯកសារដដែលនេះត្រូវបានវេចខ្ចប់ក្នុងកម្មវិធី សម្រាប់ប្រើពេលគ្មានអ៊ីនធឺណិត
const String kBundledFeedAsset = 'data/laws_feed.json';
const String kAllCategories = 'ទាំងអស់';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final (font, file) in [
      ('Battambang', 'OFL.txt'),
      ('Moul', 'OFL-Moul.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
  runApp(const YuttikaApp());
}

class YuttikaApp extends StatelessWidget {
  const YuttikaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'យុត្តិកា (Yuttika)',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const YuttikaHomeShell(),
    );
  }
}

// ==========================================
// ១. ម៉ូដែលទិន្នន័យ (Data Models)
// ==========================================
class LegalQuestion {
  final String id;
  final String category;
  final String level;
  final String tag;
  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;
  final String sourceUrl;

  const LegalQuestion({
    required this.id,
    required this.category,
    required this.level,
    required this.tag,
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
    required this.sourceUrl,
  });

  // ទិន្នន័យខ្វះ ឬខុសទម្រង់ត្រូវបោះ error ដើម្បីកុំឱ្យសំណួរខូចបង្ហាញដល់អ្នកសិក្សា
  factory LegalQuestion.fromJson(Map<String, dynamic> json) {
    final options = List<String>.from(json['options'] as List);
    final answerIndex = json['answer_index'] as int;
    RangeError.checkValidIndex(answerIndex, options, 'answer_index');
    return LegalQuestion(
      id: json['id'] as String,
      category: json['category'] as String? ?? 'ទូទៅ',
      level: json['level'] as String? ?? 'អ្នកចាប់ផ្ដើម',
      tag: json['tag'] as String? ?? '',
      question: json['question'] as String,
      options: options,
      answerIndex: answerIndex,
      explanation: json['explanation'] as String? ?? '',
      sourceUrl:
          json['source_url'] as String? ?? 'https://digitallibrary.moj.gov.kh/',
    );
  }
}

class LawAmendmentItem {
  final String id;
  final String title;
  final String reference;
  final String effectiveDate;
  final String oldText;
  final String newText;
  final String sourceUrl;

  const LawAmendmentItem({
    required this.id,
    required this.title,
    required this.reference,
    required this.effectiveDate,
    required this.oldText,
    required this.newText,
    required this.sourceUrl,
  });

  factory LawAmendmentItem.fromJson(Map<String, dynamic> json) {
    return LawAmendmentItem(
      id: json['id'] as String,
      title: json['title'] as String,
      reference: json['reference'] as String? ?? '',
      effectiveDate: json['effective_date'] as String? ?? '',
      oldText: json['old_text'] as String? ?? '',
      newText: json['new_text'] as String,
      sourceUrl:
          json['source_url'] as String? ?? 'https://digitallibrary.moj.gov.kh/',
    );
  }
}

class LawFeed {
  final String version;
  final DateTime updatedAt;
  final List<LegalQuestion> questions;
  final List<LawAmendmentItem> amendments;

  const LawFeed({
    required this.version,
    required this.updatedAt,
    required this.questions,
    required this.amendments,
  });

  factory LawFeed.parse(String rawJson) {
    final json = jsonDecode(rawJson) as Map<String, dynamic>;
    final feed = LawFeed(
      version: json['feed_version'] as String,
      updatedAt: DateTime.parse(json['updated_at'] as String),
      questions: [
        for (final e in json['approved_questions'] as List)
          LegalQuestion.fromJson(e as Map<String, dynamic>),
      ],
      amendments: [
        for (final e in json['approved_amendments'] as List)
          LawAmendmentItem.fromJson(e as Map<String, dynamic>),
      ],
    );
    if (feed.questions.isEmpty) {
      throw const FormatException('feed has no approved questions');
    }
    return feed;
  }
}

class OfficialSource {
  final String title;
  final String subtitle;
  final String url;

  const OfficialSource({
    required this.title,
    required this.subtitle,
    required this.url,
  });
}

// ==========================================
// ២. ប្រភពផ្លូវការ
// ==========================================
const List<OfficialSource> kOfficialSources = [
  OfficialSource(
    title: 'បណ្ណាល័យច្បាប់ឌីជីថល ក្រសួងយុត្តិធម៌',
    subtitle: 'ស្វែងរក និងទាញយកច្បាប់ ក្រម និងវិសោធនកម្ម PDF ផ្លូវការ',
    url: 'https://digitallibrary.moj.gov.kh/',
  ),
  OfficialSource(
    title: 'បណ្ណាល័យសៀវភៅច្បាប់ ក្រសួងយុត្តិធម៌',
    subtitle: 'ក្រមរដ្ឋប្បវេណី ក្រមនីតិវិធី ក្រមបរិស្ថាន និងច្បាប់ថ្មីៗ',
    url: 'https://www.moj.gov.kh/kh/book-library',
  ),
  OfficialSource(
    title: 'ទីស្ដីការគណៈរដ្ឋមន្ត្រី (រាជកិច្ច)',
    subtitle: 'ប្រភពដើមផ្លូវការនៃការផ្សព្វផ្សាយច្បាប់ និងលិខិតបទដ្ឋានគតិយុត្ត',
    url: 'https://www.ocm.gov.kh/',
  ),
  OfficialSource(
    title: 'ក្រុមប្រឹក្សាធម្មនុញ្ញ',
    subtitle: 'រដ្ឋធម្មនុញ្ញ និងច្បាប់ធម្មនុញ្ញស្ដីពីវិសោធនកម្ម',
    url: 'https://www.ccc.gov.kh/library.php',
  ),
  OfficialSource(
    title: 'បណ្ណាល័យ គ.ជ.អ.ប. (NCDD)',
    subtitle: 'ច្បាប់ស្ដីពីចរាចរណ៍ផ្លូវគោក ច្បាប់ផ្លូវថ្នល់ និងច្បាប់រដ្ឋបាល',
    url: 'https://library.ncdd.gov.kh/',
  ),
  OfficialSource(
    title: 'ក្រុមប្រឹក្សាអាជ្ញាកណ្ដាល',
    subtitle: 'វិសោធនកម្មច្បាប់ស្ដីពីការងារ និងការដោះស្រាយវិវាទការងារ',
    url: 'https://www.arbitrationcouncil.org/',
  ),
];

// ==========================================
// ៣. អេក្រង់មេ និងប្រព័ន្ធ Sync វិសោធនកម្មស្វ័យប្រវត្តិ
// ==========================================
class YuttikaHomeShell extends StatefulWidget {
  const YuttikaHomeShell({super.key});

  @override
  State<YuttikaHomeShell> createState() => _YuttikaHomeShellState();
}

class _YuttikaHomeShellState extends State<YuttikaHomeShell> {
  int _tabIndex = 0;
  bool _lawsOpened = false;
  LawFeed? _feed;
  String _lastSynced = 'ប្រើទិន្នន័យ Offline';
  bool _isSyncing = false;
  int _bestScore = 0;

  // Quiz state
  String _selectedCategory = kAllCategories;
  int _currentIndex = 0;
  final List<bool> _results = []; // ត្រូវ ឬខុស តាមលំដាប់សំណួរ
  int? _pickedOption;

  // Search state
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadLocalAndSync();
  }

  Future<void> _loadLocalAndSync() async {
    final bundled = LawFeed.parse(
      await rootBundle.loadString(kBundledFeedAsset),
    );
    final prefs = await SharedPreferences.getInstance();
    final cached = _tryParse(prefs.getString('yuttika_cached_feed'));
    if (!mounted) return;

    // ក្រោយ update កម្មវិធី ទិន្នន័យដែលវេចខ្ចប់មកអាចថ្មីជាងទិន្នន័យក្នុង cache
    final useCached =
        cached != null && cached.updatedAt.isAfter(bundled.updatedAt);
    setState(() {
      _bestScore = prefs.getInt('yuttika_best_score') ?? 0;
      _lastSynced = prefs.getString('yuttika_last_synced') ?? _lastSynced;
    });
    _applyFeed(useCached ? cached : bundled);

    // ទាញយកបច្ចុប្បន្នភាពស្វ័យប្រវត្តិនៅផ្ទៃខាងក្រោយ
    await _syncFromRemote(silent: true);
  }

  LawFeed? _tryParse(String? rawJson) {
    if (rawJson == null) return null;
    try {
      return LawFeed.parse(rawJson);
    } catch (e) {
      debugPrint('Ignoring unreadable law feed: $e');
      return null;
    }
  }

  void _applyFeed(LawFeed feed) {
    final before = _filteredQuestions;
    final currentId = _currentIndex < before.length
        ? before[_currentIndex].id
        : null;
    setState(() {
      _feed = feed;
      if (!_categories.contains(_selectedCategory)) {
        _selectedCategory = kAllCategories;
      }
      // បើអ្នកប្រើកំពុងលេង ហើយបញ្ជីសំណួរប្ដូរ ត្រូវចាប់ផ្ដើមវគ្គឡើងវិញ
      final after = _filteredQuestions;
      final unchanged =
          after.length == before.length &&
          (currentId == null || after[_currentIndex].id == currentId);
      if (!unchanged) _resetQuiz();
    });
  }

  void _resetQuiz() {
    _currentIndex = 0;
    _results.clear();
    _pickedOption = null;
  }

  Future<void> _syncFromRemote({bool silent = false}) async {
    if (_isSyncing || !mounted) return;
    setState(() => _isSyncing = true);

    String message;
    try {
      final resp = await http
          .get(Uri.parse(kRemoteFeedUrl))
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final body = utf8.decode(resp.bodyBytes);
        final feed = LawFeed.parse(body);
        final now = DateTime.now();
        String two(int n) => n.toString().padLeft(2, '0');
        final formatted =
            '${two(now.day)}/${two(now.month)}/${now.year} '
            '${two(now.hour)}:${two(now.minute)}';

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('yuttika_cached_feed', body);
        await prefs.setString('yuttika_last_synced', formatted);
        if (!mounted) return;
        if (!feed.updatedAt.isBefore(_feed!.updatedAt)) _applyFeed(feed);
        setState(() => _lastSynced = formatted);
        message = 'បានធ្វើបច្ចុប្បន្នភាពច្បាប់ថ្មីៗដោយជោគជ័យ!';
      } else {
        message = 'មិនទាន់អាចភ្ជាប់ Server បានទេ (HTTP ${resp.statusCode})';
      }
    } catch (e) {
      debugPrint('Law feed sync failed: $e');
      message = 'កំពុងប្រើទិន្នន័យ Offline (ពិនិត្យអ៊ីនធឺណិត ឬតំណ Feed URL)';
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
    if (!silent) _showMessage(message);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openUrl(String url) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      debugPrint('Could not open $url: $e');
    }
    if (!opened) _showMessage('មិនអាចបើកតំណ៖ $url');
  }

  int get _score => _results.where((correct) => correct).length;

  List<LegalQuestion> get _questions => _feed?.questions ?? const [];

  List<String> get _categories =>
      {kAllCategories, for (final q in _questions) q.category}.toList();

  List<LegalQuestion> get _filteredQuestions {
    if (_selectedCategory == kAllCategories) return _questions;
    return _questions.where((q) => q.category == _selectedCategory).toList();
  }

  Future<void> _goToNextQuestion(int totalCount) async {
    setState(() {
      _currentIndex++;
      _pickedOption = null;
      if (_currentIndex >= totalCount && _score > _bestScore) {
        _bestScore = _score;
      }
    });
    if (_currentIndex >= totalCount) {
      final best = _bestScore;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('yuttika_best_score', best);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const CarvedHeader(),
        title: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.gold, width: 2),
                image: const DecorationImage(
                  image: AssetImage('assets/images/portrait.png'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'យុត្តិកា',
                style: kTitleFont.copyWith(fontSize: 26, color: AppColors.gold),
              ),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(16),
          child: LotusBand(),
        ),
        actions: [
          IconButton(
            tooltip: 'ទាញវិសោធនកម្មថ្មី',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.night,
              disabledBackgroundColor: AppColors.night,
              side: const BorderSide(color: AppColors.gold),
            ),
            onPressed: _isSyncing ? null : _syncFromRemote,
            icon: _isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.gold,
                    ),
                  )
                : const Icon(Icons.sync_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _feed == null
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _tabIndex,
              children: [
                _buildTab([
                  _buildHeading('ក្រមធំៗរបស់កម្ពុជា'),
                  ...buildCodeCards(context, kCodes),
                ]),
                // បញ្ជីច្បាប់ផ្ទុកតែពេលបើកផ្ទាំងនេះលើកដំបូង
                _lawsOpened ? const LawsTab() : const SizedBox.shrink(),
                _buildTab(_buildQuizTab()),
                _buildTab(_buildAmendmentsTab()),
                _buildTab(_buildSourcesTab()),
                _buildTab(_buildAboutTab()),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() {
          _tabIndex = i;
          _lawsOpened |= i == 1;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_stories_rounded),
            label: 'ក្រម',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_books_rounded),
            label: 'ច្បាប់',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_rounded),
            label: 'ល្បែងសិក្សា',
          ),
          NavigationDestination(
            icon: Icon(Icons.compare_arrows_rounded),
            label: 'វិសោធនកម្ម',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_rounded),
            label: 'ប្រភពក្រសួង',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_rounded),
            label: 'បញ្ជាក់ច្បាប់',
          ),
        ],
      ),
    );
  }

  // លើអេក្រង់កុំព្យូទ័រ កុំឱ្យបន្ទាត់អក្សរវែងពេក ប៉ុន្តែ scroll បានពេញទទឹង
  Widget _buildTab(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.max(16.0, (constraints.maxWidth - 720) / 2);
        return ListView(
          padding: EdgeInsets.fromLTRB(side, 20, side, 28),
          children: children,
        );
      },
    );
  }

  Widget _buildHeading(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: kTitleFont.copyWith(fontSize: 18, color: AppColors.royal),
      ),
    );
  }

  // --- ផ្ទាំងទី ២៖ ល្បែងសិក្សា ---
  List<Widget> _buildQuizTab() {
    final activeList = _filteredQuestions;
    final isDone = _currentIndex >= activeList.length;

    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final cat in _categories) _buildCategoryChip(cat)],
      ),
      const SizedBox(height: 18),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            isDone
                ? 'បញ្ចប់វគ្គ ($_selectedCategory)'
                : 'ករណីទី ${_currentIndex + 1} / ${activeList.length}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildScorePill(Icons.star_rounded, 'ពិន្ទុ៖ $_score'),
              const SizedBox(width: 8),
              _buildScorePill(
                Icons.emoji_events_rounded,
                'ខ្ពស់បំផុត៖ $_bestScore',
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 12),
      _buildProgress(activeList.length),
      const SizedBox(height: 18),
      if (isDone)
        _buildResultCard(activeList.length)
      else
        _buildQuestionCard(activeList[_currentIndex], activeList.length),
    ];
  }

  Widget _buildCategoryChip(String category) {
    final style = CategoryStyle.of(category);
    final selected = category == _selectedCategory;
    return ChoiceChip(
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      avatar: Icon(
        style.icon,
        size: 18,
        color: selected ? Colors.white : style.color,
      ),
      label: Text(category),
      labelStyle: TextStyle(
        fontFamily: 'Battambang',
        fontWeight: FontWeight.bold,
        color: selected ? Colors.white : style.color,
      ),
      backgroundColor: style.tint,
      selectedColor: style.color,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      selected: selected,
      onSelected: (_) => setState(() {
        _selectedCategory = category;
        _resetQuiz();
      }),
    );
  }

  Widget _buildScorePill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE7AE),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.goldInk),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.goldInk,
            ),
          ),
        ],
      ),
    );
  }

  // មួយប្រអប់សម្រាប់មួយសំណួរ៖ បៃតង = ត្រូវ, ក្រហម = ខុស, មាស = កំពុងឆ្លើយ
  Widget _buildProgress(int total) {
    Color colorAt(int i) {
      if (i < _results.length) {
        return _results[i] ? AppColors.right : AppColors.wrong;
      }
      return i == _currentIndex ? AppColors.gold : AppColors.line;
    }

    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Container(
              height: 8,
              margin: EdgeInsets.only(right: i == total - 1 ? 0 : 5),
              decoration: BoxDecoration(
                color: colorAt(i),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildResultCard(int total) {
    return Card(
      color: AppColors.night,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
            child: Column(
              children: [
                SizedBox.square(
                  dimension: 132,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: _score / total,
                        strokeWidth: 10,
                        color: AppColors.gold,
                        backgroundColor: Colors.white24,
                      ),
                      const Icon(
                        Icons.emoji_events_rounded,
                        size: 68,
                        color: AppColors.gold,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _score * 2 >= total ? 'អបអរសាទរ!' : 'ព្យាយាមម្ដងទៀត!',
                  style: kTitleFont.copyWith(
                    fontSize: 24,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'អ្នកឆ្លើយត្រូវ $_score / $total ករណី។',
                  style: const TextStyle(fontSize: 17, color: Colors.white),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.night,
                  ),
                  onPressed: () => setState(_resetQuiz),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('លេងម្ដងទៀត'),
                ),
              ],
            ),
          ),
          const LotusBand(),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(LegalQuestion item, int totalCount) {
    final answered = _pickedOption != null;
    final style = CategoryStyle.of(item.category);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: style.color,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(style.icon, color: Colors.white, size: 34),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.tag,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          height: 1.6,
                        ),
                      ),
                      Text(
                        item.level,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  item.question,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    height: 1.75,
                  ),
                ),
                const SizedBox(height: 18),
                for (final (idx, option) in item.options.indexed)
                  _buildOption(item, idx, option, style),
                if (answered) ...[
                  const SizedBox(height: 4),
                  _buildExplanation(item),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: style.color),
                    onPressed: () => _goToNextQuestion(totalCount),
                    child: Text(
                      _currentIndex + 1 >= totalCount
                          ? 'មើលលទ្ធផលសរុប'
                          : 'ករណីបន្ទាប់',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(
    LegalQuestion item,
    int idx,
    String option,
    CategoryStyle style,
  ) {
    const letters = ['ក', 'ខ', 'គ', 'ឃ', 'ង', 'ច'];
    final answered = _pickedOption != null;
    final isRight = answered && idx == item.answerIndex;
    final isWrong = !isRight && idx == _pickedOption;
    final accent = isRight
        ? AppColors.right
        : isWrong
        ? AppColors.wrong
        : style.color;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          backgroundColor: isRight
              ? AppColors.rightTint
              : isWrong
              ? AppColors.wrongTint
              : Colors.white,
          side: BorderSide(
            color: isRight || isWrong ? accent : AppColors.line,
            width: 2,
          ),
          padding: const EdgeInsets.all(12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: answered
            ? null
            : () => setState(() {
                _pickedOption = idx;
                _results.add(idx == item.answerIndex);
              }),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: isRight || isWrong ? accent : style.tint,
              child: isRight || isWrong
                  ? Icon(
                      isRight ? Icons.check_rounded : Icons.close_rounded,
                      color: Colors.white,
                    )
                  : Text(
                      idx < letters.length ? letters[idx] : '${idx + 1}',
                      style: TextStyle(
                        fontFamily: 'Battambang',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                option,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.ink,
                  height: 1.65,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExplanation(LegalQuestion item) {
    final correct = _pickedOption == item.answerIndex;
    final accent = correct ? AppColors.right : AppColors.wrong;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: correct ? AppColors.rightTint : AppColors.wrongTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            correct ? 'ត្រឹមត្រូវ!' : 'មិនទាន់ត្រឹមត្រូវទេ',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(item.explanation, style: const TextStyle(height: 1.75)),
          _buildSourceButton('មើលប្រភពផ្លូវការ', item.sourceUrl),
        ],
      ),
    );
  }

  Widget _buildSourceButton(String label, String url) {
    return TextButton.icon(
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: () => _openUrl(url),
      icon: const Icon(Icons.open_in_new_rounded, size: 18),
      label: Text(label),
    );
  }

  // --- ផ្ទាំងទី ៣៖ វិសោធនកម្មច្បាប់ (Diff View) ---
  List<Widget> _buildAmendmentsTab() {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = _feed!.amendments.where((a) {
      return [
        a.title,
        a.oldText,
        a.newText,
        a.reference,
      ].any((text) => text.toLowerCase().contains(query));
    });
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 2),
    );

    return [
      _buildHeading('ច្បាប់ចាស់ និងច្បាប់ថ្មី'),
      TextField(
        decoration: InputDecoration(
          hintText: 'ស្វែងរកវិសោធនកម្ម (ឧ. ការងារ, មេធាវី)...',
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.royal),
          filled: true,
          fillColor: Colors.white,
          enabledBorder: border(AppColors.line),
          focusedBorder: border(AppColors.royal),
        ),
        onChanged: (val) => setState(() => _searchQuery = val),
      ),
      const SizedBox(height: 16),
      if (filtered.isEmpty)
        const Card(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Text('រកមិនឃើញវិសោធនកម្មដែលត្រូវនឹងពាក្យស្វែងរកទេ។'),
          ),
        ),
      for (final a in filtered)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: AppColors.royal,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1.6,
                        ),
                      ),
                      Text(
                        '${a.reference} | ${a.effectiveDate}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildDiffBox(
                        'មុនវិសោធនកម្ម',
                        a.oldText,
                        Icons.history_rounded,
                        AppColors.wrong,
                        AppColors.wrongTint,
                      ),
                      const SizedBox(height: 10),
                      _buildDiffBox(
                        'ក្រោយវិសោធនកម្ម',
                        a.newText,
                        Icons.verified_rounded,
                        AppColors.right,
                        AppColors.rightTint,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _buildSourceButton('ឯកសារផ្លូវការ', a.sourceUrl),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  Widget _buildDiffBox(
    String label,
    String text,
    IconData icon,
    Color color,
    Color tint,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(height: 1.75)),
        ],
      ),
    );
  }

  // --- ផ្ទាំងទី ៤៖ ប្រភពផ្លូវការក្រសួង ---
  List<Widget> _buildSourcesTab() {
    const looks = [
      (Color(0xFF143FA0), Icons.local_library_rounded),
      (Color(0xFF6B3FA0), Icons.menu_book_rounded),
      (Color(0xFFB84E00), Icons.newspaper_rounded),
      (Color(0xFFB3243F), Icons.account_balance_rounded),
      (Color(0xFF0B7A6C), Icons.folder_copy_rounded),
      (Color(0xFF7A5200), Icons.balance_rounded),
    ];
    return [
      _buildHeading('ប្រភពច្បាប់ផ្លូវការកម្ពុជា'),
      for (final (i, src) in kOfficialSources.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: looks[i % looks.length].$1,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(looks[i % looks.length].$2, color: Colors.white),
              ),
              title: Text(
                src.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(src.subtitle),
              trailing: const Icon(
                Icons.open_in_new_rounded,
                color: AppColors.inkSoft,
              ),
              onTap: () => _openUrl(src.url),
            ),
          ),
        ),
    ];
  }

  // --- ផ្ទាំងទី ៥៖ សេចក្ដីបញ្ជាក់ និងស្ថានភាព Sync ---
  List<Widget> _buildAboutTab() {
    return [
      _buildHeading('សេចក្ដីបញ្ជាក់'),
      const Card(
        color: Color(0xFFFFEFC9),
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Text(
            '១. កម្មវិធី «យុត្តិកា» ជាកម្មវិធីឯករាជ្យសម្រាប់គោលបំណងអប់រំ និងសិក្សាស្វែងយល់ចំណេះដឹងច្បាប់ទូទៅតែប៉ុណ្ណោះ មិនមានទំនាក់ទំនង និងមិនតំណាងឱ្យរាជរដ្ឋាភិបាល ក្រសួង ឬស្ថាប័ននយោបាយណាមួយឡើយ។\n\n'
            '២. ខ្លឹមសារក្នុងកម្មវិធីមិនមែនជាការប្រឹក្សាច្បាប់ផ្លូវការ ឬជំនួសមេធាវីឡើយ។ តាមច្បាប់ស្ដីពីលក្ខន្តិកៈមេធាវី មានតែមេធាវីដែលបានចុះឈ្មោះក្នុងគណៈមេធាវីប៉ុណ្ណោះទើបមានសិទ្ធិតំណាងជូនកូនក្ដី។\n\n'
            '៣. អត្ថបទច្បាប់យោងត្រូវបានដកស្រង់ពីគេហទំព័រផ្លូវការរបស់ក្រសួង និងស្ថាប័នរដ្ឋដែលមានបង្ហាញក្នុងផ្ទាំង «ប្រភពក្រសួង»។',
            style: TextStyle(height: 1.8),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.cloud_done_rounded,
                    color: Color(0xFF0B7A6C),
                    size: 34,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ជំនាន់ទិន្នន័យច្បាប់៖ ${_feed!.version}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'ធ្វើបច្ចុប្បន្នភាពចុងក្រោយ៖ $_lastSynced',
                          style: const TextStyle(color: AppColors.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _isSyncing ? null : _syncFromRemote,
                icon: const Icon(Icons.sync_rounded),
                label: const Text('ពិនិត្យច្បាប់ថ្មីឥឡូវ'),
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
