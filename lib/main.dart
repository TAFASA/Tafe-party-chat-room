import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

// --- ZEGOCLOUD INFO (GALFAMEERA) ---
const int zegoAppID = 2060158281;
const String zegoAppSign = "313f144af076daa0817ab67e875075e6dd8830fb40d6a7582c9fc13fd1ec9bf7";
// ------------------------------------

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  if (FirebaseAuth.instance.currentUser == null) {
    await FirebaseAuth.instance.signInAnonymously();
  }
  runApp(const PartyEarnApp());
}

class PartyEarnApp extends StatelessWidget {
  const PartyEarnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tafe Party Room',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.purpleAccent,
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _roomController = TextEditingController(text: "room_101");
  final TextEditingController _nameController = TextEditingController();
  final String userId = FirebaseAuth.instance.currentUser?.uid ?? "user_${Random().nextInt(99999)}";

  @override
  void initState() {
    super.initState();
    _nameController.text = "User_${userId.substring(0, 5)}";
    _initUserDoc();
  }

  Future<void> _initUserDoc() async {
    final docRef = FirebaseFirestore.instance.collection('users').doc(userId);
    final doc = await docRef.get();
    if (!doc.exists) {
      await docRef.set({
        'userId': userId,
        'coins': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  void _joinRoom(bool isHost) {
    if (_roomController.text.trim().isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LiveRoomPage(
          roomID: _roomController.text.trim(),
          userID: userId,
          userName: _nameController.text.trim(),
          isHost: isHost,
        ),
      ),
    );
  }

  void _showWithdrawDialog(int currentCoins) {
    final TextEditingController accountController = TextEditingController();
    final TextEditingController amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Maallaqa Baafachuu (Withdraw)"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Coin Qabdu: $currentCoins"),
            const SizedBox(height: 10),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Hanga Coin (Min: 100)"),
            ),
            TextField(
              controller: accountController,
              decoration: const InputDecoration(labelText: "Lakkoofsa Telebirr / Baankii"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Dhiisi")),
          ElevatedButton(
            onPressed: () async {
              int amount = int.tryParse(amountController.text) ?? 0;
              if (amount < 100 || amount > currentCoins || accountController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Hanga sirrii fi lakkoofsa herregaa galchi (Min 100)")),
                );
                return;
              }
              await FirebaseFirestore.instance.collection('withdrawals').add({
                'userId': userId,
                'amount': amount,
                'account': accountController.text.trim(),
                'status': 'pending',
                'requestedAt': FieldValue.serverTimestamp(),
              });
              await FirebaseFirestore.instance.collection('users').doc(userId).update({
                'coins': FieldValue.increment(-amount),
              });
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Gaaffiin kee ergameera!")),
                );
              }
            },
            child: const Text("Ergi"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Tafe Party Room")),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(userId).snapshots(),
        builder: (context, snapshot) {
          int coins = 0;
          if (snapshot.hasData && snapshot.data!.exists) {
            coins = snapshot.data!.get('coins') ?? 0;
          }

          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Card(
                  color: Colors.purple.withOpacity(0.2),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Coin Walitti Qabame", style: TextStyle(fontSize: 14)),
                            Text("$coins Coins", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.amber)),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _showWithdrawDialog(coins),
                          icon: const Icon(Icons.account_balance_wallet),
                          label: const Text("Withdraw"),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: "Maqaa Kee",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _roomController,
                  decoration: const InputDecoration(
                    labelText: "Lakkoofsa Kutaa (Room ID)",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 25),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                        onPressed: () => _joinRoom(true),
                        child: const Text("Kutaa Bani (Host)"),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                        onPressed: () => _joinRoom(false),
                        child: const Text("Seeni (Guest)"),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class LiveRoomPage extends StatefulWidget {
  final String roomID;
  final String userID;
  final String userName;
  final bool isHost;

  const LiveRoomPage({
    super.key,
    required this.roomID,
    required this.userID,
    required this.userName,
    required this.isHost,
  });

  @override
  State<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends State<LiveRoomPage> {
  Timer? _coinTimer;

  @override
  void initState() {
    super.initState();
    // Daqiiqaa tokko tokkoon Coin 10 dabala
    _coinTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      FirebaseFirestore.instance.collection('users').doc(widget.userID).update({
        'coins': FieldValue.increment(10),
      });
    });
  }

  @override
  void dispose() {
    _coinTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ZegoUIKitPrebuiltLiveAudioRoom(
        appID: zegoAppID,
        appSign: zegoAppSign,
        userID: widget.userID,
        userName: widget.userName,
        roomID: widget.roomID,
        config: widget.isHost
            ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
            : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience(),
      ),
    );
  }
}
