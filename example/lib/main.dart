// A small shop app with Hamla's SDK: push, screens, and in-app messages on top
// of a screen and in a slot (HamlaSlot('home_top')).
//
// Run against a Hamla server (the default is a local one, for testing):
//   flutter run --dart-define=HAMLA_BUSINESS=<businessId> --dart-define=HAMLA_API=http://localhost:4545
import 'package:flutter/material.dart';
import 'package:hamla_flutter/hamla_flutter.dart';

const _business = String.fromEnvironment('HAMLA_BUSINESS', defaultValue: 'cmvkib0ml0005kx07t7snhp1i');
const _api = String.fromEnvironment('HAMLA_API', defaultValue: 'http://localhost:4545');

const _accent = Color(0xFFE8590C);
const _background = Color(0xFFFAF7F2);
const _text = Color(0xFF1F1A17);
const _muted = Color(0xFF7A706A);

final _navigator = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // A link a message or a push opens: this app's own screens.
  Hamla.setLinkHandler((url) {
    final tab = {'robot://home': 0, 'robot://offers': 1, 'robot://orders': 2}[url];
    if (tab != null) _ShopState.current?.select(tab);
  });
  Hamla.start(_business, apiBase: _api, debugLogs: true);
  // Messages wear the app's own look.
  Hamla.setMessageTheme(accent: _accent, onAccent: Colors.white, surface: Colors.white, text: _text, muted: _muted, font: 'system-ui', radius: 22);
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'Robot Test Co',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _accent, surface: _background),
        scaffoldBackgroundColor: _background,
        useMaterial3: true,
      ),
      home: const Shop(),
    );
  }
}

class Shop extends StatefulWidget {
  const Shop({super.key});

  @override
  State<Shop> createState() => _ShopState();
}

class _ShopState extends State<Shop> {
  static _ShopState? current;
  int _tab = 0;
  static const _screens = [('Home', 'robot://home'), ('Offers', 'robot://offers'), ('Orders', 'robot://orders')];

  @override
  void initState() {
    super.initState();
    current = this;
    _report();
  }

  void select(int tab) {
    if (!mounted) return;
    setState(() => _tab = tab);
    _report();
  }

  void _report() => Hamla.screen(_screens[_tab].$1, link: _screens[_tab].$2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(bottom: false, child: [const HomePage(), const OffersPage(), const OrdersPage()][_tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: Colors.white,
        indicatorColor: _accent.withValues(alpha: 0.14),
        onDestinationSelected: select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: _accent), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.local_offer_outlined), selectedIcon: Icon(Icons.local_offer, color: _accent), label: 'Offers'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long, color: _accent), label: 'Orders'),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      ('Morning bundle', '12.00', Color(0xFFFFD8A8)),
      ('Weekend box', '24.00', Color(0xFFFFE8CC)),
      ('Fresh picks', '9.50', Color(0xFFFCC2D7)),
      ('Gift card', '20.00', Color(0xFFD3F9D8)),
      ('Tea sampler', '7.00', Color(0xFFD0EBFF)),
    ];
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Good morning', style: TextStyle(color: _muted, fontSize: 15)),
            SizedBox(height: 2),
            Text('Robot Test Co', style: TextStyle(color: _text, fontSize: 28, fontWeight: FontWeight.w700)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: const Row(children: [Icon(Icons.search, color: _muted), SizedBox(width: 10), Text('Search the shop', style: TextStyle(color: _muted, fontSize: 16))]),
          ),
        ),
        // Hamla's place in this screen: empty, it takes no space.
        const HamlaSlot('home_top'),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
          child: Text('Popular now', style: TextStyle(color: _text, fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        for (final (name, price, tone) in items) _ItemRow(name: name, price: price, tone: tone),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ItemRow extends StatefulWidget {
  const _ItemRow({required this.name, required this.price, required this.tone});
  final String name;
  final String price;
  final Color tone;

  @override
  State<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends State<_ItemRow> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
      child: Row(children: [
        Container(width: 64, height: 64, decoration: BoxDecoration(color: widget.tone, borderRadius: BorderRadius.circular(14))),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.name, style: const TextStyle(color: _text, fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('From ${widget.price}', style: const TextStyle(color: _muted, fontSize: 14)),
          ]),
        ),
        IconButton(
          icon: Icon(_saved ? Icons.favorite : Icons.favorite_border, color: _saved ? _accent : _muted),
          onPressed: () {
            setState(() => _saved = !_saved);
            // A moment only the phone knows: a message may wait for it.
            if (_saved) Hamla.track('saved_item', {'item': widget.name});
          },
        ),
      ]),
    );
  }
}

class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
      const Text('Offers', style: TextStyle(color: _text, fontSize: 28, fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      for (final (title, sub) in const [
        ('Free delivery this weekend', 'On every order, until Sunday'),
        ('2 for 1 on fresh picks', 'Today only'),
        ('10% off your next box', 'For people who saved an item'),
      ])
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: _text, fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(sub, style: const TextStyle(color: _muted, fontSize: 14)),
          ]),
        ),
    ]);
  }
}

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: Text('No orders yet', style: TextStyle(color: _muted, fontSize: 16)));
}
