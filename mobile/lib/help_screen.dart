import 'package:flutter/material.dart';

import 'cards.dart';
import 'theme.dart';

const List<(String, String)> _classic = [
  ('KARTU ANGKA', 'Mainkan jika warna atau angka cocok dengan kartu teratas.'),
  ('LEWATI (SKIP)', 'Melewati giliran pemain berikutnya.'),
  ('BALIK ARAH', 'Membalik arah permainan.'),
  ('AMBIL 2', 'Pemain berikutnya mengambil 2 kartu dan kehilangan giliran.'),
  ('PILIH WARNA', 'Pilih warna aktif berikutnya.'),
  ('AMBIL 4 + WARNA', 'Pilih warna; pemain berikutnya mengambil 4 kartu dan kehilangan giliran.'),
];

const List<(String, String)> _unollele = [
  ('KARTU ELEMENTAL', 'Angka lebih tinggi di elemen yang sama, atau pakai elemen yang jadi kelemahannya.'),
  ('NETRAL 10', 'Lawan Dragon atau elemen berangka di bawah 10. Kalah oleh elemen angka berapa pun.'),
  ('LEWATI SEMUA', 'Melewati pemain lain dan mempertahankan giliran.'),
  ('BALIK ARAH', 'Membalik arah permainan.'),
  ('DRAGON +2', 'Pemain berikutnya mengambil 2 kartu dan dilewati.'),
  ('ACAK 4', 'Buang sisa kartu ke deck, kocok, lalu ambil 4 kartu baru.'),
  ('TUKAR', 'Tukar seluruh kartu tangan dengan pemain yang dipilih.'),
  ('+1 SEMUA', 'Semua pemain lain mengambil 1 kartu.'),
  ('BUANG', 'Buang sampai 1 kartu tanpa mengaktifkan efeknya.'),
  ('RESET', 'Semua pemain aktif membuang tangan lalu ambil 7 kartu.'),
  ('PUNGUT', 'Ambil 1 kartu dari tumpukan buangan.'),
  ('BLOKIR', 'Larang 1 elemen sampai giliranmu kembali.'),
];

Map<String, dynamic> _c(String color, String value) => {'color': color, 'value': value};
Map<String, dynamic> _d(String effect) => {'type': 'dragon', 'element': 'dragon', 'effect': effect};
Map<String, dynamic> _n(String element, int number) => {'type': 'number', 'element': element, 'number': number};

final List<Map<String, dynamic>> _classicSamples = [
  _c('red', '7'), _c('blue', 'skip'), _c('green', 'reverse'), _c('yellow', 'draw2'),
  _c('wild', 'wild'), _c('wild', 'wild_draw4'),
];

final List<Map<String, dynamic>> _unolleleSamples = [
  _n('fire', 7), _n('colorless', 10),
  for (final effect in ['skip', 'switch_direction', 'draw_two', 'reroll', 'switch_hand',
      'draw_one_all', 'discard', 'reset_all', 'revive', 'block'])
    _d(effect),
];

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key, required this.unollele});
  final bool unollele;

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  late bool _unolleleTab = widget.unollele;

  Widget _tab(String label, bool value) => Expanded(
        child: PixelButton(
          height: 44,
          color: _unolleleTab == value ? const Color(0xFF5B2BA8) : bgColor,
          border: _unolleleTab == value ? Colors.white : cyan,
          onTap: () => setState(() => _unolleleTab = value),
          child: Text(label, style: body()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final entries = _unolleleTab ? _unollele : _classic;
    return Scaffold(
      backgroundColor: bgColor,
      body: ArcadeBackground(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('INFO KARTU', style: pixel(15, yellow)),
              SquareButton(tooltip: 'Tutup', onTap: () => Navigator.pop(context), child: Text('X', style: pixel(14))),
            ]),
            const SizedBox(height: 12),
            Row(children: [_tab('CLASSIC', false), const SizedBox(width: 8), _tab('UNOLLELE', true)]),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return Container(
                    color: panelColor,
                    padding: const EdgeInsets.all(8),
                    child: Row(children: [
                      CardFace(
                        card: (_unolleleTab ? _unolleleSamples : _classicSamples)[index],
                        width: 64,
                        height: 96,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(entry.$1, style: body(20, yellow)),
                          Text(entry.$2, style: body(19)),
                        ]),
                      ),
                    ]),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
