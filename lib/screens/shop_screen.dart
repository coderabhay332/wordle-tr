import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/strings.dart';
import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_display.dart';
import '../widgets/screen_header.dart';

class _ShopItem {
  const _ShopItem(this.title, this.subtitle, this.coins, this.price);
  final String title;
  final String subtitle;
  final int coins;
  final String price;
}

const List<_ShopItem> _coinPacks = [
  _ShopItem('Küçük Paket', 'Başlangıç için', 500, '₺19,99'),
  _ShopItem('Orta Paket', 'En çok tercih edilen', 1200, '₺39,99'),
  _ShopItem('Büyük Paket', 'Daha fazla oyun', 3000, '₺79,99'),
  _ShopItem('Dev Paket', 'En iyi değer', 7000, '₺149,99'),
];

const List<_ShopItem> _hintBundles = [
  _ShopItem('3 İpucu', '3 × ${GameConstants.hintCost} coin değerinde', 450, '₺14,99'),
  _ShopItem('10 İpucu', '10 × ${GameConstants.hintCost} coin değerinde', 1500, '₺44,99'),
  _ShopItem('5 Ok', '5 × ${GameConstants.dartCost} coin değerinde', 625, '₺19,99'),
];

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  /// INTEGRATION POINT: replace with a real in-app purchase flow
  /// (Google Play Billing). Until then the purchase is simulated locally.
  Future<void> _buy(BuildContext context, _ShopItem item) async {
    final game = context.read<GameState>();
    final s = S.of(game.language);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.title),
        content: Row(
          children: [
            const CoinIcon(size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s.purchaseBody(item.coins, item.price)),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancelButton)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.buyButton)),
        ],
      ),
    );
    if (ok == true) {
      game.addCoins(item.coins, capped: false);
      messenger.showSnackBar(SnackBar(content: Text(s.coinGranted(item.coins))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final s = context.s;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    var i = 0;
    Widget section(String title, List<_ShopItem> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
              child: Text(title.toUpperCase(),
                  style: text.labelLarge!.copyWith(
                      fontWeight: FontWeight.w900, letterSpacing: 1)),
            ),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ShopCard(item: item, onBuy: () => _buy(context, item))
                    .animate()
                    .fadeIn(delay: (60 * i++).ms, duration: 300.ms)
                    .slideX(begin: 0.08, end: 0, duration: 300.ms),
              ),
          ],
        );
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          ScreenHeader(
            title: s.shopTitle,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [CoinDisplay(coins: game.coins)],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                section(s.coinPacksSection, _coinPacks),
                section(s.hintBundlesSection, _hintBundles),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.item, required this.onBuy});
  final _ShopItem item;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.emptyOutline),
      ),
      child: Row(
        children: [
          const CoinIcon(size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    style: text.titleMedium!
                        .copyWith(fontWeight: FontWeight.w900)),
                Text(item.subtitle,
                    style: text.bodySmall!.copyWith(color: c.subtleText)),
                const SizedBox(height: 2),
                Text('${item.coins} coin',
                    style: text.titleSmall!.copyWith(
                        color: AppColors.coin, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          FilledButton(
            onPressed: onBuy,
            style: FilledButton.styleFrom(
              backgroundColor: c.correct,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
            child: Text(item.price,
                style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}
