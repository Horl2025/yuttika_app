import 'dart:convert';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';

/// ក្រម ឬច្បាប់ដែលវេចខ្ចប់ក្នុងកម្មវិធី។ ឯកសារបង្កើតដោយ tool/build_codes.py និង tool/build_laws.py។
/// articleCount មិនរាប់មាត្រាស្ទួនដែលបន្ថែមដោយវិសោធនកម្ម។
class CodeInfo {
  final String id;
  final String title;
  final String subtitle;
  final int articleCount;

  final String folder;

  /// ឈ្មោះរូបក្រប បើខុសពី id (ក្របមួយអាចមានច្បាប់ច្រើន)។
  final String? _cover;

  const CodeInfo(
    this.id,
    this.title,
    this.subtitle,
    this.articleCount, {
    this.folder = 'codes',
    this._cover,
  });

  String get cover => _cover ?? id;

  String get asset => 'data/$folder/$id.json';
}

const List<CodeInfo> kCodes = [
  CodeInfo(
    'civil',
    'ក្រមរដ្ឋប្បវេណី',
    'កិច្ចសន្យា ទ្រព្យសម្បត្តិ គ្រួសារ និងមរតក',
    1304,
  ),
  CodeInfo('penal', 'ក្រមព្រហ្មទណ្ឌ', 'បទល្មើស ការទទួលខុសត្រូវ និងទោស', 672),
  CodeInfo(
    'criminal_procedure',
    'ក្រមនីតិវិធីព្រហ្មទណ្ឌ',
    'ការស៊ើបអង្កេត ការស៊ើបសួរ និងការជំនុំជម្រះ',
    612,
  ),
  CodeInfo(
    'civil_procedure',
    'ក្រមនីតិវិធីរដ្ឋប្បវេណី',
    'របៀបប្ដឹង ជំនុំជម្រះ និងអនុវត្តសាលក្រម',
    586,
  ),
];

class CodeSection {
  final int level;
  final String label;
  final String title;
  final int start;

  const CodeSection(this.level, this.label, this.title, this.start);
}

class CodeArticle {
  final String number;
  final String title;
  final List<String> paragraphs;
  final String? note;
  late final String _searchText = normalizeKhmer(
    '$title ${paragraphs.join(' ')}',
  );

  CodeArticle(this.number, this.title, this.paragraphs, this.note);

  String get heading => 'មាត្រា $number';
}

class LawCode {
  final String title;
  final String reference;
  final String status;
  final String sourceUrl;
  final List<CodeSection> sections;
  final List<CodeArticle> articles;

  const LawCode({
    required this.title,
    required this.reference,
    required this.status,
    required this.sourceUrl,
    required this.sections,
    required this.articles,
  });

  factory LawCode.parse(String rawJson) {
    final json = jsonDecode(rawJson) as Map<String, dynamic>;
    return LawCode(
      title: json['title'] as String,
      reference: json['reference'] as String,
      status: json['status'] as String,
      sourceUrl: json['source_url'] as String,
      sections: [
        for (final s in (json['sections'] as List).cast<Map<String, dynamic>>())
          CodeSection(
            s['level'] as int,
            s['label'] as String,
            s['title'] as String,
            s['start'] as int,
          ),
      ],
      articles: [
        for (final a in (json['articles'] as List).cast<Map<String, dynamic>>())
          CodeArticle(
            a['n'] as String,
            a['t'] as String,
            List<String>.from(a['p'] as List),
            a['note'] as String?,
          ),
      ],
    );
  }

  /// លេខសុទ្ធ (១២ ឬ 12) រកតាមលេខមាត្រា ក្រៅពីនេះរកក្នុងចំណងជើង និងអត្ថបទ។
  List<int> search(String query) {
    final needle = normalizeKhmer(query);
    if (needle.isEmpty) return const [];
    final number = RegExp(r'^(?:មាត្រា)?([០-៩]+)$').firstMatch(needle)?[1];
    return [
      for (final (i, a) in articles.indexed)
        if (number != null
            ? a.number.split(' ').first == number
            : a._searchText.contains(needle))
          i,
    ];
  }

  /// អត្ថបទសម្រាប់ចម្លង៖ ឈ្មោះច្បាប់ លេខមាត្រា ហើយអត្ថបទពេញ។
  String copyText(CodeArticle article) => [
    [
      '$title ${article.heading}',
      if (article.title.isNotEmpty) article.title,
    ].join('៖ '),
    ...article.paragraphs,
  ].join('\n').replaceAll('\u200b', '');

  /// ផ្នែកដែលមាត្រានេះស្ថិតនៅ ពីធំទៅតូច។
  List<CodeSection> pathOf(int article) {
    final path = <CodeSection>[];
    for (final section in sections) {
      if (section.start > article) break;
      path
        ..removeWhere((s) => s.level >= section.level)
        ..add(section);
    }
    return path;
  }
}

/// ធ្វើឱ្យអក្សរដែលមើលឃើញដូចគ្នាប្រៀបធៀបគ្នាបាន៖ ជើង ដ/ត, ឲ/ឱ, លេខឡាតាំង/ខ្មែរ និងដកឃ្លា។
String normalizeKhmer(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[\s\u200b\u200c\u200d]+'), '')
    .replaceAll('\u17d2ដ', '\u17d2ត')
    .replaceAll('ឲ', 'ឱ')
    .replaceAllMapped(
      RegExp('[0-9]'),
      (m) => String.fromCharCode(0x17e0 + int.parse(m[0]!)),
    );

String khmerNumber(int n) => normalizeKhmer('$n');

final Map<String, Future<LawCode>> _cache = {};

Future<LawCode> _loadCode(CodeInfo info) => _cache[info.id] ??= rootBundle
    .loadString(info.asset, cache: false)
    .then(LawCode.parse);

EdgeInsets pagePadding(double width) {
  final side = math.max(16.0, (width - 720) / 2);
  return EdgeInsets.fromLTRB(side, 16, side, 28);
}

/// ចំនួនកាតក្នុងមួយជួរ៖ ២ លើទូរសព្ទ, ៣ លើអេក្រង់ធំ។
int cardColumns(double width) => width >= 640 ? 3 : 2;

/// កាតមួយជួរ កម្ពស់ស្មើគ្នា។ ជួរមិនពេញទុកកន្លែងទំនេរ។
Widget buildCardRow(List<Widget> cards, int columns) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < columns; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: i < cards.length ? cards[i] : const SizedBox()),
        ],
      ],
    ),
  ),
);

/// កាតក្រម ឬច្បាប់៖ រូបតំណាងលើផ្ទៃពណ៌ ហើយចំណងជើងនៅខាងក្រោម។
class LawCard extends StatelessWidget {
  final CategoryStyle style;
  final String title;
  final String? subtitle;
  final String footer;
  final Color footerColor;

  /// រូបក្របសៀវភៅពិតក្នុង assets/covers។ បើគ្មាន ប្រើរូបតំណាង។
  final String? cover;

  /// កាតតូចសម្រាប់ច្បាប់ដែលមានតែតំណ PDF។
  final bool isLink;
  final VoidCallback onTap;

  const LawCard({
    super.key,
    required this.style,
    required this.title,
    this.subtitle,
    required this.footer,
    this.footerColor = AppColors.inkSoft,
    this.cover,
    this.isLink = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cover != null)
            _buildCover()
          else
            Container(
              height: isLink ? 44 : 84,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              color: isLink ? style.tint : style.color,
              child: isLink
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(style.icon, color: style.color, size: 24),
                        Icon(
                          Icons.open_in_new_rounded,
                          color: style.color,
                          size: 18,
                        ),
                      ],
                    )
                  : Icon(style.icon, color: Colors.white, size: 44),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: isLink ? 14 : 16,
                      height: 1.6,
                      fontWeight: isLink ? null : FontWeight.bold,
                      color: isLink ? AppColors.ink : style.color,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(fontSize: 14, height: 1.6),
                    ),
                  const SizedBox(height: 8),
                  const Spacer(),
                  Text(
                    footer,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: footerColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildCover() => Container(
    height: isLink ? 172 : 204,
    color: style.tint,
    padding: const EdgeInsets.all(12),
    child: Stack(
      alignment: Alignment.center,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Image.asset(
            'assets/covers/$cover.jpg',
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
        if (isLink)
          Align(
            alignment: Alignment.topRight,
            child: Icon(
              Icons.open_in_new_rounded,
              color: style.color,
              size: 18,
            ),
          ),
      ],
    ),
  );
}

/// ក្រឡាកាតក្រម ឬច្បាប់ដែលអានអត្ថបទពេញបាន។
class CodeCardGrid extends StatelessWidget {
  final List<CodeInfo> infos;

  const CodeCardGrid(this.infos, {super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // ៤ កាតត្រូវជា ២×២ ជានិច្ច កុំឱ្យសល់មួយឯកោ
      final columns = infos.length == 4 ? 2 : cardColumns(constraints.maxWidth);
      return Column(
        children: [
          for (final row in infos.slices(columns))
            buildCardRow([
              for (final info in row)
                LawCard(
                  style: CategoryStyle.of(info.title),
                  title: info.title,
                  subtitle: info.subtitle,
                  cover: info.cover,
                  footer: '${khmerNumber(info.articleCount)} មាត្រា',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CodeScreen(info: info),
                    ),
                  ),
                ),
            ], columns),
        ],
      );
    },
  );
}

AppBar codeAppBar(String title, Color color) => AppBar(
  backgroundColor: color,
  toolbarHeight: 64,
  titleSpacing: 0,
  title: Text(
    title,
    style: const TextStyle(
      fontFamily: 'Battambang',
      fontSize: 19,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
  ),
);

/// មាតិកា និងការស្វែងរកក្នុងក្រមមួយ។
class CodeScreen extends StatefulWidget {
  final CodeInfo info;

  const CodeScreen({super.key, required this.info});

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  late final Future<LawCode> _code = _loadCode(widget.info);
  final Set<int> _expanded = {};
  String _query = '';

  CategoryStyle get _style => CategoryStyle.of(widget.info.title);

  // ជួរដែលកំពុងបង្ហាញ៖ ផ្នែកខាងក្នុងលេចឡើងតែពេលផ្នែកធំរបស់វាត្រូវបានបើក
  List<({int? section, int? article})> _rows(LawCode code) {
    final rows = <({int? section, int? article})>[];
    final open = <int>[];
    for (final (i, section) in code.sections.indexed) {
      open.removeWhere((s) => code.sections[s].level >= section.level);
      final visible = open.every(_expanded.contains);
      open.add(i);
      if (!visible) continue;
      rows.add((section: i, article: null));
      if (!_expanded.contains(i)) continue;
      final end = i + 1 < code.sections.length
          ? code.sections[i + 1].start
          : code.articles.length;
      for (var a = section.start; a < end; a++) {
        rows.add((section: null, article: a));
      }
    }
    return rows;
  }

  void _toggle(LawCode code, int index) => setState(() {
    if (_expanded.remove(index)) return;
    _expanded.add(index);
    // បើខាងក្នុងមានផ្នែកតែមួយ បើកវាភ្លាម កុំឱ្យត្រូវចុចច្រើនដង
    var i = index;
    while (i + 1 < code.sections.length) {
      final next = code.sections[i + 1];
      final siblings = code.sections
          .skip(i + 1)
          .takeWhile((s) => s.level > code.sections[i].level)
          .where((s) => s.level == next.level)
          .length;
      if (next.level <= code.sections[i].level || siblings != 1) break;
      _expanded.add(++i);
    }
  });

  void _open(LawCode code, int article) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          ArticleScreen(code: code, initialIndex: article, style: _style),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: codeAppBar(widget.info.title, _style.color),
      body: FutureBuilder(
        future: _code,
        builder: (context, snapshot) {
          final code = snapshot.data;
          if (snapshot.hasError) {
            return const Center(child: Text('មិនអាចបើកឯកសារនេះបានទេ។'));
          }
          if (code == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final searching = _query.trim().isNotEmpty;
          final hits = code.search(_query);
          final rows = searching
              ? [for (final i in hits) (section: null, article: i)]
              : _rows(code);
          return LayoutBuilder(
            builder: (context, constraints) => ListView.builder(
              padding: pagePadding(constraints.maxWidth),
              itemCount: rows.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return _buildTop(code, searching ? hits.length : null);
                }
                final row = rows[i - 1];
                return row.section != null
                    ? _buildSection(code, row.section!)
                    : _buildArticle(code, row.article!, searching);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildTop(LawCode code, int? hitCount) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 2),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'លេខមាត្រា ឬពាក្យ (ឧ. ១២)...',
              prefixIcon: Icon(Icons.search_rounded, color: _style.color),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: border(AppColors.line),
              focusedBorder: border(_style.color),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 12),
          if (hitCount != null)
            Text(
              hitCount == 0
                  ? 'រកមិនឃើញមាត្រាដែលត្រូវនឹងពាក្យស្វែងរកទេ។'
                  : 'ឃើញ ${khmerNumber(hitCount)} មាត្រា',
              style: const TextStyle(fontWeight: FontWeight.bold),
            )
          else
            Text(
              [
                code.reference,
                if (code.status.isNotEmpty) code.status,
              ].join('\n'),
              style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
            ),
        ],
      ),
    );
  }

  Widget _buildSection(LawCode code, int index) {
    final section = code.sections[index];
    final open = _expanded.contains(index);
    final top = section.level == 1;
    return Padding(
      padding: EdgeInsets.only(left: 10.0 * (section.level - 1), bottom: 8),
      child: Material(
        color: top ? _style.color : _style.tint,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () => _toggle(code, index),
          title: Text(
            section.title.isEmpty
                ? section.label
                : '${section.label}៖ ${section.title}',
            style: TextStyle(
              fontSize: top ? 16 : 15,
              height: 1.6,
              fontWeight: FontWeight.bold,
              color: top ? Colors.white : AppColors.ink,
            ),
          ),
          trailing: Icon(
            open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
            color: top ? Colors.white : _style.color,
          ),
        ),
      ),
    );
  }

  Widget _buildArticle(LawCode code, int index, bool showSnippet) {
    final article = code.articles[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: () => _open(code, index),
          title: Text(
            article.heading,
            style: TextStyle(fontWeight: FontWeight.bold, color: _style.color),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (article.title.isNotEmpty)
                Text(
                  article.title,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: AppColors.ink,
                  ),
                ),
              // ច្បាប់ភាគច្រើនគ្មានចំណងជើងមាត្រា ដូច្នេះបង្ហាញដើមអត្ថបទជំនួស
              if (showSnippet || article.title.isEmpty)
                Text(
                  article.paragraphs.first,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(height: 1.6),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// អានមាត្រាមួយម្ដងៗ អូសទៅឆ្វេងស្ដាំដើម្បីទៅមាត្រាជាប់គ្នា។
class ArticleScreen extends StatefulWidget {
  final LawCode code;
  final int initialIndex;
  final CategoryStyle style;

  const ArticleScreen({
    super.key,
    required this.code,
    required this.initialIndex,
    required this.style,
  });

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index) {
    _pages.jumpToPage(index);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _copy() async {
    final article = widget.code.articles[_index];
    try {
      await Clipboard.setData(
        ClipboardData(text: widget.code.copyText(article)),
      );
    } catch (e) {
      debugPrint('Could not copy: $e');
      _showMessage('មិនអាចចម្លងបានទេ។ សូមអូសជ្រើសអត្ថបទ រួចចម្លងដោយដៃ។');
      return;
    }
    _showMessage('បានចម្លង${article.heading}');
  }

  Future<void> _openSource() async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(widget.code.sourceUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      debugPrint('Could not open ${widget.code.sourceUrl}: $e');
    }
    if (!opened) _showMessage('មិនអាចបើកតំណ៖ ${widget.code.sourceUrl}');
  }

  @override
  Widget build(BuildContext context) {
    final last = widget.code.articles.length - 1;
    return Scaffold(
      appBar: codeAppBar(widget.code.title, widget.style.color),
      body: PageView.builder(
        controller: _pages,
        itemCount: widget.code.articles.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) => _buildArticle(i),
      ),
      bottomNavigationBar: Material(
        color: Colors.white,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'មាត្រាមុន',
                  onPressed: _index == 0 ? null : () => _go(_index - 1),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                TextButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('ចម្លងមាត្រានេះ'),
                ),
                IconButton(
                  tooltip: 'មាត្រាបន្ទាប់',
                  onPressed: _index == last ? null : () => _go(_index + 1),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArticle(int index) {
    final article = widget.code.articles[index];
    final path = widget.code.pathOf(index);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: pagePadding(constraints.maxWidth),
        child: SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                [
                  for (final s in path)
                    s.title.isEmpty ? s.label : '${s.label} ${s.title}',
                ].join(' › '),
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.7,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      article.heading,
                      style: kTitleFont.copyWith(
                        fontSize: 20,
                        color: widget.style.color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: widget.style.color,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: widget.style.color),
                    ),
                    onPressed: _copy,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('ចម្លងអត្ថបទ'),
                  ),
                ],
              ),
              if (article.title.isNotEmpty)
                Text(
                  article.title,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.7,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if (article.note != null)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEFC9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    article.note!,
                    style: const TextStyle(height: 1.7),
                  ),
                ),
              for (final paragraph in article.paragraphs)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    paragraph,
                    style: const TextStyle(fontSize: 17, height: 1.85),
                  ),
                ),
              const Divider(height: 40, color: AppColors.line),
              const Text(
                'អត្ថបទនេះបម្លែងពីឯកសារ PDF ដោយកុំព្យូទ័រ អាចមានកំហុសអក្សរ និងអាចមិនទាន់រួមបញ្ចូលវិសោធនកម្មចុងក្រោយ។ សម្រាប់ការប្រើផ្លូវការ សូមផ្ទៀងផ្ទាត់ជាមួយឯកសារដើម។',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.7,
                  color: AppColors.inkSoft,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: _openSource,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('មើលឯកសារដើម'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
