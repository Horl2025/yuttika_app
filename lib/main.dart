import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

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
    yield LicenseEntryWithLineBreaks([
      'Battambang',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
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
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Battambang',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A56DB)),
        scaffoldBackgroundColor: const Color(0xFFF3F6FB),
      ),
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
  LawFeed? _feed;
  String _lastSynced = 'ប្រើទិន្នន័យ Offline';
  bool _isSyncing = false;
  int _bestScore = 0;

  // Quiz state
  String _selectedCategory = kAllCategories;
  int _currentIndex = 0;
  int _score = 0;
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
    _score = 0;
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
        backgroundColor: const Color(0xFF1A56DB),
        foregroundColor: Colors.white,
        title: const Text.rich(
          TextSpan(
            text: '⚖️ យុត្តិកា ',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            children: [
              TextSpan(
                text: '(Yuttika)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.normal,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'ទាញវិសោធនកម្មថ្មី',
            onPressed: _isSyncing ? null : _syncFromRemote,
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.sync),
          ),
        ],
      ),
      body: _feed == null
          ? const Center(child: CircularProgressIndicator())
          // លើអេក្រង់កុំព្យូទ័រ កុំឱ្យបន្ទាត់អក្សរវែងពេក
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: IndexedStack(
                  index: _tabIndex,
                  children: [
                    _buildQuizTab(),
                    _buildAmendmentsTab(),
                    _buildSourcesTab(),
                    _buildAboutTab(),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            label: 'ល្បែងសិក្សា',
          ),
          NavigationDestination(
            icon: Icon(Icons.compare_arrows),
            label: 'វិសោធនកម្ម',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance),
            label: 'ប្រភពក្រសួង',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline),
            label: 'បញ្ជាក់ច្បាប់',
          ),
        ],
      ),
    );
  }

  // --- ផ្ទាំងទី ១៖ ល្បែងសិក្សា ---
  Widget _buildQuizTab() {
    final activeList = _filteredQuestions;
    final isDone = _currentIndex >= activeList.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final cat in _categories)
              ChoiceChip(
                label: Text(cat),
                selected: cat == _selectedCategory,
                onSelected: (_) => setState(() {
                  _selectedCategory = cat;
                  _resetQuiz();
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              isDone
                  ? 'បញ្ចប់វគ្គ ($_selectedCategory)'
                  : 'ករណីទី ${_currentIndex + 1} / ${activeList.length}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'ពិន្ទុ៖ $_score  |  ខ្ពស់បំផុត៖ $_bestScore',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A56DB),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: _currentIndex / activeList.length,
          minHeight: 7,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(height: 14),
        if (isDone)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 44)),
                  const SizedBox(height: 8),
                  const Text(
                    'អបអរសាទរ!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text('អ្នកឆ្លើយត្រូវ $_score / ${activeList.length} ករណី។'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => setState(_resetQuiz),
                    icon: const Icon(Icons.replay),
                    label: const Text('លេងម្ដងទៀត'),
                  ),
                ],
              ),
            ),
          )
        else
          _buildQuestionCard(activeList[_currentIndex], activeList.length),
      ],
    );
  }

  // Chip របស់ Flutter កាត់អក្សរវែងចោល ដូច្នេះប្រើស្លាកដែលអាចចុះបន្ទាត់បាន
  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _buildQuestionCard(LegalQuestion item, int totalCount) {
    final answered = _pickedOption != null;
    final isExpert = item.level == 'អ្នកជំនាញ';

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _buildTag(item.tag, const Color(0xFFE0ECFF)),
                _buildTag(
                  item.level,
                  isExpert ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.question,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 14),
            for (final (idx, option) in item.options.indexed)
              _buildOption(item, idx, option),
            if (answered) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: const Border(
                    left: BorderSide(color: Color(0xFF1A56DB), width: 4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _pickedOption == item.answerIndex
                          ? '✅ ត្រឹមត្រូវ!'
                          : '❌ មិនទាន់ត្រឹមត្រូវទេ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(item.explanation, style: const TextStyle(height: 1.6)),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => _openUrl(item.sourceUrl),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('មើលប្រភពផ្លូវការ'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _goToNextQuestion(totalCount),
                  child: Text(
                    _currentIndex + 1 >= totalCount
                        ? 'មើលលទ្ធផលសរុប'
                        : 'ករណីបន្ទាប់ →',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOption(LegalQuestion item, int idx, String option) {
    final answered = _pickedOption != null;
    var background = Colors.white;
    var border = Colors.grey.shade300;
    if (answered && idx == item.answerIndex) {
      background = const Color(0xFFDCFCE7);
      border = const Color(0xFF16A34A);
    } else if (idx == _pickedOption) {
      background = const Color(0xFFFEE2E2);
      border = const Color(0xFFDC2626);
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          backgroundColor: background,
          side: BorderSide(color: border, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: answered
            ? null
            : () => setState(() {
                _pickedOption = idx;
                if (idx == item.answerIndex) _score++;
              }),
        child: Text(
          option,
          style: const TextStyle(color: Color(0xFF1B2430), height: 1.5),
        ),
      ),
    );
  }

  // --- ផ្ទាំងទី ២៖ វិសោធនកម្មច្បាប់ (Diff View) ---
  Widget _buildAmendmentsTab() {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = _feed!.amendments.where((a) {
      return [
        a.title,
        a.oldText,
        a.newText,
        a.reference,
      ].any((text) => text.toLowerCase().contains(query));
    });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'ស្វែងរកវិសោធនកម្ម (ឧ. ការងារ, មេធាវី)...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (val) => setState(() => _searchQuery = val),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('រកមិនឃើញវិសោធនកម្មដែលត្រូវនឹងពាក្យស្វែងរកទេ។'),
            ),
          ),
        for (final a in filtered)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${a.reference} | ${a.effectiveDate}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 10),
                  _buildDiffBox(
                    'មុនវិសោធនកម្ម៖ ${a.oldText}',
                    const Color(0xFFFEF2F2),
                    const Color(0xFFDC2626),
                  ),
                  const SizedBox(height: 8),
                  _buildDiffBox(
                    'ក្រោយវិសោធនកម្ម៖ ${a.newText}',
                    const Color(0xFFF0FDF4),
                    const Color(0xFF16A34A),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _openUrl(a.sourceUrl),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('ឯកសារផ្លូវការ'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDiffBox(String text, Color background, Color accent) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13)),
    );
  }

  // --- ផ្ទាំងទី ៣៖ ប្រភពផ្លូវការក្រសួង ---
  Widget _buildSourcesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'ប្រភពឯកសារច្បាប់ផ្លូវការកម្ពុជា',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Color(0xFF1E3A8A),
          ),
        ),
        const SizedBox(height: 10),
        for (final src in kOfficialSources)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(
                src.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(src.subtitle),
              trailing: const Icon(Icons.open_in_new, color: Color(0xFF1A56DB)),
              onTap: () => _openUrl(src.url),
            ),
          ),
      ],
    );
  }

  // --- ផ្ទាំងទី ៤៖ សេចក្ដីបញ្ជាក់ និងស្ថានភាព Sync ---
  Widget _buildAboutTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFFFFBEB),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFFCD34D)),
          ),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'សេចក្ដីបញ្ជាក់ និងការបដិសេធការទទួលខុសត្រូវ',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Text(
                  '១. កម្មវិធី «យុត្តិកា» ជាកម្មវិធីឯករាជ្យសម្រាប់គោលបំណងអប់រំ និងសិក្សាស្វែងយល់ចំណេះដឹងច្បាប់ទូទៅតែប៉ុណ្ណោះ មិនមានទំនាក់ទំនង និងមិនតំណាងឱ្យរាជរដ្ឋាភិបាល ក្រសួង ឬស្ថាប័ននយោបាយណាមួយឡើយ។\n\n'
                  '២. ខ្លឹមសារក្នុងកម្មវិធីមិនមែនជាការប្រឹក្សាច្បាប់ផ្លូវការ ឬជំនួសមេធាវីឡើយ។ តាមច្បាប់ស្ដីពីលក្ខន្តិកៈមេធាវី មានតែមេធាវីដែលបានចុះឈ្មោះក្នុងគណៈមេធាវីប៉ុណ្ណោះទើបមានសិទ្ធិតំណាងជូនកូនក្ដី។\n\n'
                  '៣. អត្ថបទច្បាប់យោងត្រូវបានដកស្រង់ពីគេហទំព័រផ្លូវការរបស់ក្រសួង និងស្ថាប័នរដ្ឋដែលមានបង្ហាញក្នុងផ្ទាំង «ប្រភពក្រសួង»។',
                  style: TextStyle(height: 1.65),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.cloud_done_outlined,
              color: Color(0xFF1A56DB),
            ),
            title: Text('ជំនាន់ទិន្នន័យច្បាប់៖ ${_feed!.version}'),
            subtitle: Text('ធ្វើបច្ចុប្បន្នភាពចុងក្រោយ៖ $_lastSynced'),
            trailing: FilledButton.tonal(
              onPressed: _isSyncing ? null : _syncFromRemote,
              child: const Text('ពិនិត្យឥឡូវ'),
            ),
          ),
        ),
      ],
    );
  }
}
