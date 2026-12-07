import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class CheatSheetScreen extends StatelessWidget {
  const CheatSheetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panduan Ubin & Pola Mahjong'),
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('1. Jenis Ubin (Tile Categories)'),
          const SizedBox(height: 8),
          _buildInfoCard(
            title: 'Dots / Tong (1p - 9p)',
            subtitle: 'Simbol lingkaran kecil hingga besar.',
            icon: Icons.lens,
          ),
          _buildInfoCard(
            title: 'Bamboo / Suo (1s - 9s)',
            subtitle: 'Simbol batang bambu (1 Bambu berupa burung).',
            icon: Icons.filter_vintage,
          ),
          _buildInfoCard(
            title: 'Characters / Wan (1m - 9m)',
            subtitle: 'Simbol karakter tulisan Kanji/Mandarin.',
            icon: Icons.font_download,
          ),
          _buildInfoCard(
            title: 'Winds & Dragons (Angin & Naga)',
            subtitle: 'Angin (East, South, West, North) & Naga (Red, Green, White).',
            icon: Icons.explore,
          ),
          _buildInfoCard(
            title: 'Flowers & Seasons (Bunga Bonus)',
            subtitle: 'Memberikan +1 Fan instan tanpa merusak kombinasi utama.',
            icon: Icons.local_florist,
          ),
          const SizedBox(height: 20),

          _buildSectionHeader('2. Pola Kombinasi Utama'),
          const SizedBox(height: 8),
          _buildPatternCard(
            name: 'Chow (Urutan)',
            description: '3 ubin berurutan dalam suit yang sama (Contoh: 1s-2s-3s).',
            badge: 'Sequence',
          ),
          _buildPatternCard(
            name: 'Pung (Kembar 3)',
            description: '3 ubin identik sama persis (Contoh: 5p-5p-5p).',
            badge: 'Triplet',
          ),
          _buildPatternCard(
            name: 'Kong (Kembar 4)',
            description: '4 ubin identik sama persis (Contoh: Red-Red-Red-Red).',
            badge: 'Quad',
          ),
          _buildPatternCard(
            name: 'Pair (Pasangan Mata)',
            description: '2 ubin identik untuk mengunci tangan menang (Contoh: East-East).',
            badge: 'Pair',
          ),
          const SizedBox(height: 20),

          _buildSectionHeader('3. Daftar Fan Pemula Paling Mudah'),
          const SizedBox(height: 8),
          _buildFanCard(
            name: 'All Simples (Tanyao)',
            fan: 1,
            detail: 'Gunakan ubin angka 2-8 saja tanpa ubin 1, 9, Angin, atau Naga.',
          ),
          _buildFanCard(
            name: 'Pung Dragon / Wind',
            fan: 1,
            detail: 'Kumpulkan 3 ubin Naga (Red/Green/White) atau Angin Timur.',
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
            name: 'Full Flush (Chinitsu)',
            fan: 6,
            detail: 'Gunakan 1 suit saja murni tanpa ubin Naga/Angin.',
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
        color: AppColors.cyan,
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.cyan),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                color: AppColors.emerald.withValues(alpha: 0.2),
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
                  color: Colors.black,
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
