import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'codes.dart';
import 'theme.dart';

/// ច្បាប់ដែលមានអត្ថបទពេញក្នុងកម្មវិធី។ ឯកសារបង្កើតដោយ tool/build_laws.py។
const List<CodeInfo> kLaws = [
  CodeInfo(
    'constitution',
    'រដ្ឋធម្មនុញ្ញនៃព្រះរាជាណាចក្រកម្ពុជា',
    'ច្បាប់កំពូល រួមវិសោធនកម្មដល់ឆ្នាំ ២០២៥',
    160,
    folder: 'laws',
  ),
  CodeInfo(
    'trafficking',
    'ច្បាប់ស្ដីពីការបង្ក្រាបអំពើជួញដូរមនុស្ស និងអំពើធ្វើអាជីវកម្មផ្លូវភេទ',
    'ឆ្នាំ ២០០៨',
    52,
    folder: 'laws',
  ),
  CodeInfo(
    'banking',
    'ច្បាប់ស្ដីពីគ្រឹះស្ថានធនាគារ និងហិរញ្ញវត្ថុ',
    'ឆ្នាំ ១៩៩៩',
    76,
    folder: 'laws',
  ),
  CodeInfo(
    'negotiable_instruments',
    'ច្បាប់ស្ដីពីឧបករណ៍អាចជួញដូរបាន និងប្រតិបត្តិការទូទាត់សងប្រាក់',
    'មូលប្បទានប័ត្រ និងរូបិយាណត្តិ ឆ្នាំ ២០០៥',
    234,
    folder: 'laws',
  ),
  CodeInfo(
    'hiv',
    'ច្បាប់ស្ដីពីការបង្ការ និងការប្រយុទ្ធទប់ស្កាត់ការរីករាលដាលមេរោគអេដស៍/ជំងឺអេដស៍',
    'ឆ្នាំ ២០០២',
    53,
    folder: 'laws',
  ),
  CodeInfo(
    'biosafety',
    'ច្បាប់ស្ដីពីជីវសុវត្ថិភាព',
    'ឆ្នាំ ២០០៨',
    45,
    folder: 'laws',
  ),
];

/// ច្បាប់ដែលមានតែតំណទៅ PDF ផ្លូវការ (ភាគច្រើនជារូបស្កេន)។
class LawLink {
  final String title;
  final String year;
  final String field;
  final String url;

  /// ឆ្នាំនៃច្បាប់ថ្មីជាងលើប្រធានបទដដែល បើស្គាល់។
  final String? newer;
  late final String _searchText = normalizeKhmer('$title $year');

  LawLink(this.title, this.year, this.field, this.url, this.newer);

  static List<LawLink> parseAll(String rawJson) => [
    for (final l in (jsonDecode(rawJson) as List).cast<Map<String, dynamic>>())
      LawLink(
        l['t'] as String,
        l['y'] as String,
        l['f'] as String,
        l['u'] as String,
        l['newer'] as String?,
      ),
  ];
}

Future<List<LawLink>>? _links;

Future<List<LawLink>> _loadLinks() => _links ??= rootBundle
    .loadString('data/laws/index.json', cache: false)
    .then(LawLink.parseAll);

/// បណ្ណក្នុងផ្ទាំង «ក្រម» ដែលបើកបញ្ជីច្បាប់។
Widget buildLawsCard(BuildContext context) => Card(
  color: AppColors.night,
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    leading: const Icon(
      Icons.library_books_rounded,
      color: AppColors.gold,
      size: 36,
    ),
    title: const Text(
      'បញ្ជីច្បាប់កម្ពុជា',
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),
    subtitle: const Text(
      'រដ្ឋធម្មនុញ្ញ និងច្បាប់តាមវិស័យ',
      style: TextStyle(color: Colors.white),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white),
    onTap: () =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const LawsScreen())),
  ),
);

class LawsScreen extends StatefulWidget {
  const LawsScreen({super.key});

  @override
  State<LawsScreen> createState() => _LawsScreenState();
}

class _LawsScreenState extends State<LawsScreen> {
  static const _all = 'ទាំងអស់';

  final Future<List<LawLink>> _future = _loadLinks();
  String _query = '';
  String _field = _all;

  Future<void> _open(LawLink law) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(law.url),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      debugPrint('Could not open ${law.url}: $e');
    }
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('មិនអាចបើកតំណ៖ ${law.url}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: codeAppBar('បញ្ជីច្បាប់កម្ពុជា', AppColors.night),
      body: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('មិនអាចបើកឯកសារនេះបានទេ។'));
          }
          final all = snapshot.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final needle = normalizeKhmer(_query);
          final links = [
            for (final l in all)
              if ((_field == _all || l.field == _field) &&
                  l._searchText.contains(needle))
                l,
          ];
          final full = [
            for (final info in kLaws)
              if (_field == _all &&
                  normalizeKhmer('${info.title} ${info.subtitle}')
                      .contains(needle))
                info,
          ];
          final top = [
            _buildSearch(),
            const SizedBox(height: 12),
            _buildFields({for (final l in all) l.field}),
            const SizedBox(height: 16),
            if (full.isNotEmpty) ...[
              _buildHeading('អានអត្ថបទពេញ (ប្រើ Offline បាន)'),
              ...buildCodeCards(context, full),
              const SizedBox(height: 8),
            ],
            _buildHeading('ឯកសារ PDF ផ្លូវការ (${khmerNumber(links.length)})'),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'ចុចដើម្បីបើកនៅគេហទំព័ររដ្ឋ ត្រូវការអ៊ីនធឺណិត។ ឯកសារភាគច្រើនជារូបស្កេន។ '
                'បញ្ជីនេះមានច្បាប់ចាស់ៗផង ហើយមិនទាន់ផ្ទៀងផ្ទាត់ថាច្បាប់នីមួយៗនៅមានសុពលភាពឬទេ។',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.7,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
          ];
          return LayoutBuilder(
            builder: (context, constraints) => ListView.builder(
              padding: pagePadding(constraints.maxWidth),
              itemCount: links.length + 1,
              itemBuilder: (context, i) => i == 0
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: top,
                    )
                  : _buildLink(links[i - 1]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppColors.royal,
      ),
    ),
  );

  Widget _buildSearch() {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 2),
    );
    return TextField(
      decoration: InputDecoration(
        hintText: 'ឈ្មោះច្បាប់ ឬឆ្នាំ...',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.royal),
        filled: true,
        fillColor: Colors.white,
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.royal),
      ),
      onChanged: (value) => setState(() => _query = value),
    );
  }

  Widget _buildFields(Set<String> fields) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final field in [_all, ...fields])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(field),
              selected: _field == field,
              showCheckmark: false,
              selectedColor: AppColors.royal,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                fontFamily: 'Battambang',
                color: _field == field ? Colors.white : AppColors.ink,
              ),
              onSelected: (_) => setState(() => _field = field),
            ),
          ),
      ],
    ),
  );

  Widget _buildLink(LawLink law) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Card(
      child: ListTile(
        onTap: () => _open(law),
        title: Text(
          law.title,
          style: const TextStyle(fontSize: 15, height: 1.7),
        ),
        subtitle: Text(
          [
            'ឆ្នាំ ${law.year}',
            if (_field == _all) law.field,
            if (law.newer != null)
              'មានច្បាប់ថ្មីជាងលើប្រធានបទនេះ (${law.newer})',
          ].join(' · '),
          style: TextStyle(
            fontSize: 13,
            height: 1.6,
            color: law.newer == null ? AppColors.inkSoft : AppColors.goldInk,
          ),
        ),
        trailing: const Icon(
          Icons.open_in_new_rounded,
          size: 20,
          color: AppColors.royal,
        ),
      ),
    ),
  );
}
