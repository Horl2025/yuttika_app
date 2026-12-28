import 'package:material_ui/material_ui.dart';

// ពណ៌យកតាម icon៖ ខៀវរាជ មាស និងផ្ទៃក្រែម
abstract final class AppColors {
  static const royal = Color(0xFF143FA0);
  static const night = Color(0xFF0E2C73);
  static const gold = Color(0xFFF5BE46);
  static const goldInk = Color(0xFF7A5200);
  static const cream = Color(0xFFFFF7E6);
  static const ink = Color(0xFF1C2333);
  static const inkSoft = Color(0xFF596178);
  static const line = Color(0xFFE9DDC4);
  static const right = Color(0xFF14803C);
  static const rightTint = Color(0xFFE0F5E6);
  static const wrong = Color(0xFFC0282D);
  static const wrongTint = Color(0xFFFCE6E5);
}

const kTitleFont = TextStyle(fontFamily: 'Moul', height: 1.7);

class CategoryStyle {
  final Color color;
  final Color tint;
  final IconData icon;

  const CategoryStyle(this.color, this.tint, this.icon);

  static const _known = {
    'ទាំងអស់': CategoryStyle(
      AppColors.royal,
      Color(0xFFE3EBFC),
      Icons.apps_rounded,
    ),
    'ច្បាប់ការងារ': CategoryStyle(
      Color(0xFFB84E00),
      Color(0xFFFFEBD9),
      Icons.engineering_rounded,
    ),
    'វិជ្ជាជីវៈច្បាប់': CategoryStyle(
      Color(0xFF6B3FA0),
      Color(0xFFF0E7FA),
      Icons.gavel_rounded,
    ),
    'កម្មសិទ្ធិបញ្ញា': CategoryStyle(
      Color(0xFF0B7A6C),
      Color(0xFFDDF4F0),
      Icons.lightbulb_rounded,
    ),
    'រដ្ឋធម្មនុញ្ញ': CategoryStyle(
      Color(0xFFB3243F),
      Color(0xFFFCE5EA),
      Icons.account_balance_rounded,
    ),
    'ក្រមរដ្ឋប្បវេណី': CategoryStyle(
      Color(0xFF1B6E3C),
      Color(0xFFE1F3E7),
      Icons.family_restroom_rounded,
    ),
    'ក្រមនីតិវិធីរដ្ឋប្បវេណី': CategoryStyle(
      Color(0xFF00687A),
      Color(0xFFDCF1F5),
      Icons.balance_rounded,
    ),
    'ក្រមព្រហ្មទណ្ឌ': CategoryStyle(
      Color(0xFF9C2A2A),
      Color(0xFFFBE6E3),
      Icons.local_police_rounded,
    ),
    'ក្រមនីតិវិធីព្រហ្មទណ្ឌ': CategoryStyle(
      Color(0xFF5A4300),
      Color(0xFFF7EBCB),
      Icons.manage_search_rounded,
    ),
    'រដ្ឋធម្មនុញ្ញនៃព្រះរាជាណាចក្រកម្ពុជា': CategoryStyle(
      Color(0xFFB3243F),
      Color(0xFFFCE5EA),
      Icons.account_balance_rounded,
    ),
    'ច្បាប់ស្ដីពីការបង្ក្រាបអំពើជួញដូរមនុស្ស និងអំពើធ្វើអាជីវកម្មផ្លូវភេទ':
        CategoryStyle(
          Color(0xFF9C2A2A),
          Color(0xFFFBE6E3),
          Icons.shield_rounded,
        ),
    'ច្បាប់ស្ដីពីគ្រឹះស្ថានធនាគារ និងហិរញ្ញវត្ថុ': CategoryStyle(
      Color(0xFF0B7A6C),
      Color(0xFFDDF4F0),
      Icons.savings_rounded,
    ),
    'ច្បាប់ស្ដីពីឧបករណ៍អាចជួញដូរបាន និងប្រតិបត្តិការទូទាត់សងប្រាក់':
        CategoryStyle(
          Color(0xFF00687A),
          Color(0xFFDCF1F5),
          Icons.receipt_long_rounded,
        ),
    'ច្បាប់ស្ដីពីការបង្ការ និងការប្រយុទ្ធទប់ស្កាត់ការរីករាលដាលមេរោគអេដស៍/ជំងឺអេដស៍':
        CategoryStyle(
          Color(0xFF6B3FA0),
          Color(0xFFF0E7FA),
          Icons.health_and_safety_rounded,
        ),
    'ច្បាប់ស្ដីពីជីវសុវត្ថិភាព': CategoryStyle(
      Color(0xFF1B6E3C),
      Color(0xFFE1F3E7),
      Icons.eco_rounded,
    ),
    // វិស័យក្នុងបញ្ជីច្បាប់ (data/laws/index.json)
    'ស្ថាប័នរដ្ឋ និងរដ្ឋបាល': CategoryStyle(
      Color(0xFFB3243F),
      Color(0xFFFCE5EA),
      Icons.account_balance_rounded,
    ),
    'យុត្តិធម៌ និងព្រហ្មទណ្ឌ': CategoryStyle(
      Color(0xFF9C2A2A),
      Color(0xFFFBE6E3),
      Icons.gavel_rounded,
    ),
    'ការបោះឆ្នោត និងគណបក្ស': CategoryStyle(
      Color(0xFF6B3FA0),
      Color(0xFFF0E7FA),
      Icons.how_to_vote_rounded,
    ),
    'ការងារ និងសង្គម': CategoryStyle(
      Color(0xFFB84E00),
      Color(0xFFFFEBD9),
      Icons.engineering_rounded,
    ),
    'ពាណិជ្ជកម្ម និងកម្មសិទ្ធិបញ្ញា': CategoryStyle(
      Color(0xFF0B7A6C),
      Color(0xFFDDF4F0),
      Icons.storefront_rounded,
    ),
    'ហិរញ្ញវត្ថុ ធនាគារ និងពន្ធ': CategoryStyle(
      Color(0xFF5A4300),
      Color(0xFFF7EBCB),
      Icons.payments_rounded,
    ),
    'ដីធ្លី សំណង់ និងបរិស្ថាន': CategoryStyle(
      Color(0xFF1B6E3C),
      Color(0xFFE1F3E7),
      Icons.landscape_rounded,
    ),
    'ដឹកជញ្ជូន ថាមពល និងទូរគមន៍': CategoryStyle(
      Color(0xFF00687A),
      Color(0xFFDCF1F5),
      Icons.local_shipping_rounded,
    ),
    'សុខាភិបាល': CategoryStyle(
      Color(0xFF9B2C6B),
      Color(0xFFFBE4F1),
      Icons.health_and_safety_rounded,
    ),
    'ថវិកាប្រចាំឆ្នាំ': CategoryStyle(
      Color(0xFF44546A),
      Color(0xFFE8ECF2),
      Icons.calculate_rounded,
    ),
    'សន្ធិសញ្ញា និងការអនុម័តយល់ព្រម': CategoryStyle(
      Color(0xFF143CA0),
      Color(0xFFE3EBFC),
      Icons.handshake_rounded,
    ),
  };

  // ប្រភេទថ្មីពី feed ដែលមិនទាន់មានពណ៌ ប្រើពណ៌ខៀវ
  static CategoryStyle of(String category) =>
      _known[category] ??
      const CategoryStyle(
        AppColors.royal,
        Color(0xFFE3EBFC),
        Icons.menu_book_rounded,
      );
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.royal,
    primary: AppColors.royal,
    surface: Colors.white,
    onSurface: AppColors.ink,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Battambang',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.night,
      foregroundColor: Colors.white,
      toolbarHeight: 92,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        textStyle: const TextStyle(
          fontFamily: 'Battambang',
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.gold,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.night
              : AppColors.inkSoft,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontFamily: 'Battambang',
          fontSize: 12,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          color: selected ? AppColors.night : AppColors.inkSoft,
        );
      }),
    ),
  );
}

/// ផ្ទៃក្បាលកម្មវិធី៖ រូបថតចម្លាក់ខ្មែរពណ៌មាស (ប្រើដោយមានការអនុញ្ញាត) ដដែលៗតាមទទឹងអេក្រង់។
class CarvedHeader extends StatelessWidget {
  const CarvedHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.night,
        image: DecorationImage(
          image: AssetImage('assets/images/kbach.webp'),
          fit: BoxFit.fitHeight,
          repeat: ImageRepeat.repeatX,
          alignment: Alignment.centerRight,
        ),
      ),
      // ផ្ទៃងងឹតខាងឆ្វេង (ទទឹងថេរ) ដើម្បីឱ្យឈ្មោះកម្មវិធីអានច្បាស់
      child: Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: 250,
          height: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.night, AppColors.night, Color(0x000E2C73)],
                stops: [0, 0.7, 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ក្បាច់ត្របកឈូកពណ៌មាស ដាក់តាមគែមក្រោមនៃផ្ទាំងក្បាល។
class LotusBand extends StatelessWidget {
  final double height;

  const LotusBand({super.key, this.height = 16});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(double.infinity, height),
        painter: const _LotusPainter(),
      ),
    );
  }
}

class _LotusPainter extends CustomPainter {
  const _LotusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()..color = AppColors.gold;
    final inner = Paint()..color = AppColors.night;
    final base = size.height - 3;
    final count = (size.width / (size.height * 1.5)).ceil();
    final step = size.width / count;

    Path petal(double center, double halfWidth, double tip) => Path()
      ..moveTo(center - halfWidth, base)
      ..cubicTo(
        center - halfWidth,
        base * 0.45,
        center - halfWidth * 0.35,
        base * 0.4,
        center,
        tip,
      )
      ..cubicTo(
        center + halfWidth * 0.35,
        base * 0.4,
        center + halfWidth,
        base * 0.45,
        center + halfWidth,
        base,
      )
      ..close();

    for (var i = 0; i < count; i++) {
      final center = step * (i + 0.5);
      canvas
        ..drawPath(petal(center, step * 0.46, 0), gold)
        ..drawPath(petal(center, step * 0.3, base * 0.32), inner)
        ..drawPath(petal(center, step * 0.13, base * 0.55), gold);
    }
    canvas.drawRect(Rect.fromLTWH(0, base, size.width, 3), gold);
  }

  @override
  bool shouldRepaint(_LotusPainter oldDelegate) => false;
}
