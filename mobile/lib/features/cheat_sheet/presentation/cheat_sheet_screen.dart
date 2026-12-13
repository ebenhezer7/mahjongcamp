import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class CheatSheetScreen extends StatefulWidget {
  const CheatSheetScreen({super.key});

  @override
  State<CheatSheetScreen> createState() => _CheatSheetScreenState();
}

class _CheatSheetScreenState extends State<CheatSheetScreen> {
  String _selectedCategory = 'Semua';

  final List<String> _categories = const [
    'Semua',
    'Mengenal Ubin',
    'Pola Kombinasi',
    'Poin Pemula',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panduan Ubin & Pola Mahjong'),
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Filter Chips Header Bar
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            color: AppColors.surface,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((category) {
                  final isSelected = _selectedCategory == category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedCategory = category;
                          });
                        }
                      },
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.background,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      ),
                      side: BorderSide(
                        color: isSelected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Main List View Content
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Highlight Winning Formula Banner for Beginners
                if (_selectedCategory == 'Semua' || _selectedCategory == 'Pola Kombinasi') ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.emerald, width: 1.5),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.stars, color: AppColors.emerald, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Rumus Menang Pemula:',
                              style: TextStyle(
                                color: AppColors.emerald,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 6),
                        Text(
                          '4 Kombinasi (Chow / Pung / Kong) + 1 Pasang Mata (Pair) = Total 14 Ubin Utama',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 1. Mengenal Ubin Category
                if (_selectedCategory == 'Semua' || _selectedCategory == 'Mengenal Ubin') ...[
                  _buildSectionHeader('1. Mengenal Jenis Ubin'),
                  const SizedBox(height: 8),
                  _buildUnicodeTileCard(
                    title: 'Dots / Tong (1p - 9p)',
                    symbols: '🀙 🀚 🀛 🀜 🀝 🀞 🀟 🀠 🀡',
                    subtitle: 'Ubin berlingkaran kecil hingga besar.',
                  ),
                  _buildUnicodeTileCard(
                    title: 'Bamboo / Suo (1s - 9s)',
                    symbols: '🀐 🀑 🀒 🀓 🀔 🀕 🀖 🀗 🀘',
                    subtitle: 'Ubin bertema batang bambu (1 Bambu berupa burung).',
                  ),
                  _buildUnicodeTileCard(
                    title: 'Characters / Wan (1m - 9m)',
                    symbols: '🀇 🀈 🀉 🀊 🀋 🀌 🀍 🀎 🀏',
                    subtitle: 'Ubin berpola karakter Kanji/Mandarin.',
                  ),
                  _buildUnicodeTileCard(
                    title: 'Winds / Angin (East, South, West, North)',
                    symbols: '🀀 🀁 🀂 🀃',
                    subtitle: 'Ubin arah mata angin.',
                  ),
                  _buildUnicodeTileCard(
                    title: 'Dragons / Naga (Red, Green, White)',
                    symbols: '🀄 🀅 🀆',
                    subtitle: 'Ubin kehormatan naga merah, hijau, dan putih.',
                  ),
                  _buildUnicodeTileCard(
                    title: 'Flowers & Seasons / Bunga Bonus',
                    symbols: '🀢 🀣 🀤 🀥 🀦 🀧 🀨 🀩',
                    subtitle: 'Ubin bonus instan +1 Fan tanpa merusak kombinasi utama.',
                  ),
                  const SizedBox(height: 20),
                ],

                // 2. Pola Kombinasi Category
                if (_selectedCategory == 'Semua' || _selectedCategory == 'Pola Kombinasi') ...[
                  _buildSectionHeader('2. Pola Kombinasi Utama'),
                  const SizedBox(height: 8),
                  _buildPatternCard(
                    name: 'Chow (Urutan)',
                    description: '3 ubin berurutan dalam suit yang sama (Contoh: 🀐 🀑 🀒 / 1s-2s-3s).',
                    badge: 'Sequence',
                  ),
                  _buildPatternCard(
                    name: 'Pung (Kembar 3)',
                    description: '3 ubin identik sama persis (Contoh: 🀄 🀄 🀄 / Red-Red-Red).',
                    badge: 'Triplet',
                  ),
                  _buildPatternCard(
                    name: 'Kong (Kembar 4)',
                    description: '4 ubin identik sama persis (Contoh: 🀀 🀀 🀀 🀀 / East-East-East-East).',
                    badge: 'Quad',
                  ),
                  _buildPatternCard(
                    name: 'Pair (Pasangan Mata)',
                    description: '2 ubin identik untuk mengunci tangan menang (Contoh: 🀅 🀅 / Green-Green).',
                    badge: 'Pair',
                  ),
                  const SizedBox(height: 20),
                ],

                // 3. Poin Pemula Category
                if (_selectedCategory == 'Semua' || _selectedCategory == 'Poin Pemula') ...[
                  _buildSectionHeader('3. Daftar Fan Pemula Paling Mudah'),
                  const SizedBox(height: 8),
                  _buildFanCard(
                    name: 'All Simples (Tanyao)',
                    fan: 1,
                    detail: 'Gunakan ubin angka 2-8 saja tanpa ubin 1, 9, Angin, atau Naga.',
                  ),
                  _buildFanCard(
                    name: 'Pung/Kong Dragon & Wind',
                    fan: 1,
                    detail: 'Kumpulkan 3/4 ubin Naga (Red/Green/White) atau Angin Timur.',
                  ),
                  _buildFanCard(
                    name: 'All Pungs (Toitoi)',
                    fan: 2,
                    detail: 'Buat 4 kombinasi utama berupa ubin kembar (Pung/Kong).',
                  ),
                  _buildFanCard(
                    name: 'Half Flush (Honitsu)',
                    fan: 3,
                    detail: 'Gunakan 1 suit saja ditambah ubin Naga/Angin.',
                  ),
                  _buildFanCard(
                    name: 'Seven Pairs (Chiitoitsu)',
                    fan: 4,
                    detail: 'Susun 7 pasang ubin kembar di tangan.',
                  ),
                  _buildFanCard(
                    name: 'Full Flush (Chinitsu)',
                    fan: 6,
                    detail: 'Gunakan 1 suit saja murni tanpa ubin Naga/Angin.',
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildUnicodeTileCard({
    required String title,
    required String symbols,
    required String subtitle,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              symbols,
              style: const TextStyle(
                fontSize: 22,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatternCard({
    required String name,
    required String description,
    required String badge,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.emerald.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.emerald),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: AppColors.emerald,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFanCard({
    required String name,
    required int fan,
    required String detail,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.amber,
              child: Text(
                '+$fan',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
