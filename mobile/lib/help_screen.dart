import 'package:flutter/material.dart';

import 'cards.dart';
import 'theme.dart';

const List<(String, String, String)> _classic = [
  ('1-9', 'KARTU ANGKA', 'Mainkan jika warna atau angka cocok dengan kartu teratas.'),
  ('SKIP', 'SKIP', 'Melewati giliran pemain berikutnya.'),
  ('REV', 'REVERSE', 'Membalik arah permainan.'),
  ('+2', 'DRAW 2', 'Pemain berikutnya mengambil 2 kartu dan kehilangan giliran.'),
  ('W', 'WILD', 'Pilih warna aktif berikutnya.'),
  ('+4', 'WILD DRAW 4', 'Pilih warna; pemain berikutnya mengambil 4 kartu dan kehilangan giliran.'),
];

const List<(String, String, String)> _unollele = [
  ('1-10', 'KARTU ELEMENTAL', 'Angka lebih tinggi di elemen yang sama, atau pakai elemen yang jadi kelemahannya.'),
  ('10', 'NETRAL 10', 'Lawan Dragon atau elemen berangka di bawah 10. Kalah oleh elemen angka berapa pun.'),
  ('SKIP', 'SKIP ALL', 'Melewati pemain lain dan mempertahankan giliran.'),
  ('REV', 'REVERSE', 'Membalik arah permainan.'),
  ('+2', 'DRAGON +2', 'Pemain berikutnya mengambil 2 kartu dan dilewati.'),
  ('R4', 'REROLL 4', 'Buang sisa kartu ke deck, kocok, lalu ambil 4 kartu baru.'),
  ('SWAP', 'SWITCH', 'Tukar seluruh kartu tangan dengan pemain yang dipilih.'),
  ('+1', '+1 ALL', 'Semua pemain lain mengambil 1 kartu.'),
  ('DIS', 'DISCARD', 'Buang sampai 1 kartu tanpa mengaktifkan efeknya.'),
  ('RST', 'RESET ALL', 'Semua pemain aktif membuang tangan lalu ambil 7 kartu.'),
  ('RVV', 'REVIVE', 'Ambil 1 kartu dari tumpukan buangan.'),
  ('BLK', 'BLOCK', 'Larang 1 elemen sampai giliranmu kembali.'),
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
                      Container(
                        width: 48,
                        height: 44,
                        alignment: Alignment.center,
                        color: _unolleleTab ? elementColor(index == 1 ? 'colorless' : 'dragon') : redCard,
                        child: Text(entry.$1, style: pixel(9)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(entry.$2, style: body(20, yellow)),
                          Text(entry.$3, style: body(19)),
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
