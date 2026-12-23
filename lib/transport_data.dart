import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'kobis_data.dart';
export 'kobis_data.dart';

String tl(int cents) {
  final p = (cents.abs() / 100).toStringAsFixed(2).split('.');
  final whole = p[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return '${cents < 0 ? '-' : ''}$whole,${p[1]} ₺';
}

String greeting(DateTime date) {
  final h = date.hour;
  if (h < 5) return 'Geceye merhaba!';
  if (h < 11) return 'Günaydın!';
  if (h < 17) return 'İyi günler!';
  if (h < 21) return 'İyi akşamlar!';
  return 'İyi geceler!';
}

String getDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
const cardNames = ['Tam Kart', 'Öğrenci Kartı', 'Dijital Kart'];
const cardProviders = ['Kentkart', 'KOBİL', 'KOBİL'];
String cardNumber(int i, {bool masked = false}) =>
    masked ? '6370 •••• •••• ${4023 + i}' : '6370 6003 1879 ${4023 + i}';

enum TransitMode { bus, tram, ferry }

TransitMode modeForLine(String line) {
  final name = line.toLowerCase();
  if (name.contains('akçaray') || name.contains('tramvay'))
    return TransitMode.tram;
  if (name.contains('vapur') || name.contains('deniz'))
    return TransitMode.ferry;
  return TransitMode.bus;
}

class Ride {
  final DateTime at;
  final int card, fare;
  final String line;
  const Ride(this.at, this.card, this.fare, this.line);
  TransitMode get mode => modeForLine(line);
}

class WalletEvent {
  final String title, detail;
  final int amount;
  const WalletEvent(this.title, this.detail, this.amount);
}

class KobisDemoRide {
  final String bike, station;
  final DateTime started;
  DateTime? returned;
  String? returnStation;
  KobisDemoRide(this.bike, this.station) : started = DateTime.now();
}

class RilloState extends ChangeNotifier {
  final SharedPreferences? prefs;
  final KobisFeed kobis;
  List<int> balances = [
    114000,
    24550,
    8500,
    60000,
  ]; // account followed by cards
  List<bool> frozenCards = [false, false, false];
  int card = 2, scope = -1, monthlyGoal = 150000;
  bool showNumber = false, notifications = true;
  int favoriteCard = 2, lowBalanceLimit = 5000;
  final Map<String, bool> preferences = {
    'lowBalance': true,
    'journeys': true,
    'disruptions': true,
    'campaigns': false,
    'email': false,
    'sms': false,
    'quietHours': false,
    'hideBalance': false,
    'reduceMotion': false,
  };
  String name = 'Halil Anık',
      email = 'halil.anik@example.com',
      phone = '0532 ••• •• 41';
  final List<Ride> rides = [];
  final List<WalletEvent> events = [];
  KobisDemoRide? bikeRide;
  final List<KobisDemoRide> bikeHistory = [];
  String? startBikeDemo(String bike, String station) {
    if (bikeRide != null) return 'Önce devam eden sürüşünü tamamla.';
    if (frozenCards[2]) return 'Dijital Kartın dondurulmuş. Önce kullanıma aç.';
    bikeRide = KobisDemoRide(bike, station);
    notifyListeners();
    return null;
  }

  void finishBikeDemo(String station) {
    final ride = bikeRide;
    if (ride == null) return;
    ride.returned = DateTime.now();
    ride.returnStation = station;
    bikeHistory.insert(0, ride);
    bikeRide = null;
    notifyListeners();
  }

  RilloState([this.prefs, KobisFeed? feed]) : kobis = feed ?? KobisFeed() {
    final raw = prefs?.getString('rillo.transport.v2');
    if (raw != null) {
      try {
        final j = jsonDecode(raw);
        final b = List<int>.from(j['balances']);
        final f = List<bool>.from(j['frozen']);
        if (b.length == 4 && b.every((v) => v >= 0) && f.length == 3) {
          balances = b;
          frozenCards = f;
        }
        monthlyGoal = j['goal'] ?? monthlyGoal;
        notifications = j['notifications'] ?? true;
        email = j['email'] ?? email;
        name = j['name'] ?? name;
        phone = j['phone'] ?? phone;
        favoriteCard = j['digitalCardReady'] == true
            ? (j['favoriteCard'] as int? ?? 2).clamp(0, 2)
            : 2;
        lowBalanceLimit = j['lowBalanceLimit'] as int? ?? 5000;
        final saved = j['preferences'];
        if (saved is Map) {
          for (final key in preferences.keys.toList()) {
            if (saved[key] is bool) preferences[key] = saved[key];
          }
        }
        card = favoriteCard;
      } catch (_) {}
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (var day = 0; day < 365; day++) {
      for (var trip = 0; trip < (day % 4) + 1; trip++) {
        final ci = (day + trip) % 3;
        rides.add(
          Ride(
            today
                .subtract(Duration(days: day))
                .add(Duration(hours: 8 + trip * 3)),
            ci,
            ci == 1 ? 1400 : 2800,
            [
              '200 • İzmit – Gebze',
              '10 • Otogar – Umuttepe',
              '41 • İzmit – Derince',
              'Akçaray • Otogar – Plajyolu',
              'Vapur • İzmit – Gölcük',
            ][(day + trip * 2) % 5],
          ),
        );
      }
    }
  }
  int get account => balances[0];
  int get total => balances.fold(0, (a, b) => a + b);
  int balanceOf(int wallet) => balances[wallet + 1];
  int get scopedBalance => scope < 0 ? total : balanceOf(scope);
  bool get frozen => frozenCards[card];
  String walletName(int i) => i < 0 ? 'Hesabım' : cardNames[i];
  void changed() {
    prefs?.setString(
      'rillo.transport.v2',
      jsonEncode({
        'balances': balances,
        'frozen': frozenCards,
        'goal': monthlyGoal,
        'notifications': notifications,
        'email': email,
        'phone': phone,
        'name': name,
        'favoriteCard': favoriteCard,
        'digitalCardReady': true,
        'lowBalanceLimit': lowBalanceLimit,
        'preferences': preferences,
      }),
    );
    notifyListeners();
  }

  String? transfer(int from, int to, int amount) {
    if (from < -1 || from > 2 || to < -1 || to > 2)
      return 'Geçerli hesapları seçin.';
    if (from == to) return 'Kaynak ve hedef farklı olmalı.';
    if (amount <= 0) return 'Geçerli bir tutar girin.';
    if ((from >= 0 && frozenCards[from]) || (to >= 0 && frozenCards[to]))
      return 'Dondurulmuş kartla aktarım yapılamaz.';
    if (balanceOf(from) < amount) return 'Kaynak bakiyesi yetersiz.';
    balances[from + 1] -= amount;
    balances[to + 1] += amount;
    events.insert(
      0,
      WalletEvent(
        'Bakiye aktarımı',
        '${walletName(from)} → ${walletName(to)}',
        amount,
      ),
    );
    changed();
    return null;
  }

  String? load(int target, int amount) {
    if (target < -1 || target > 2 || amount < 100 || amount > 200000)
      return '1–2.000 TL arasında tutar girin.';
    if (target >= 0 && frozenCards[target])
      return 'Kart dondurulmuş. Önce kullanıma açın.';
    balances[target + 1] += amount;
    events.insert(0, WalletEvent('Bakiye eklendi', walletName(target), amount));
    changed();
    return null;
  }

  String? verifyFreeze(int target, String password, String sms) {
    if (password != '123456') return 'Şifre hatalı.';
    if (sms != '654321') return 'SMS doğrulama kodu hatalı.';
    frozenCards[target] = !frozenCards[target];
    changed();
    return null;
  }

  Iterable<Ride> get scopedRides =>
      rides.where((r) => scope < 0 || r.card == scope);
  int spendSince(DateTime start) => scopedRides
      .where((r) => !r.at.isBefore(start) && r.at.isBefore(DateTime.now()))
      .fold(0, (a, r) => a + r.fare);
}
