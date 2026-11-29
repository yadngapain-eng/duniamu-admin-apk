
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() => runApp(const AdminApp());

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Duniamu Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B1120),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF1E293B)),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: Colors.blueAccent),
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _tokenController = TextEditingController();
  final _storage = const FlutterSecureStorage();

  void _login() async {
    if (_tokenController.text.isEmpty) return;
    final res = await http.get(
      Uri.parse('https://api.github.com/user'),
      headers: {'Authorization': 'token ${_tokenController.text}'},
    );
    if (res.statusCode == 200) {
      await _storage.write(key: 'gh_token', value: _tokenController.text);
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardPage()));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Token tidak valid!'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.admin_panel_settings, size: 80, color: Colors.blueAccent),
              const SizedBox(height: 20),
              const Text('DUNIAMU ADMIN', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
              const SizedBox(height: 30),
              TextField(
                controller: _tokenController,
                decoration: const InputDecoration(labelText: 'GitHub Token', border: OutlineInputBorder(), prefixIcon: Icon(Icons.key)),
                obscureText: true,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, padding: const EdgeInsets.all(16)),
                  onPressed: _login,
                  child: const Text('Login', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _storage = const FlutterSecureStorage();
  String? _token;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  void _loadToken() async {
    _token = await _storage.read(key: 'gh_token');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Admin')),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(20),
        mainAxisSpacing: 20,
        crossAxisSpacing: 20,
        children: [
          _buildMenu(context, 'Kelola Novel', Icons.book, () {
            if (_token != null) Navigator.push(context, MaterialPageRoute(builder: (_) => NovelListPage(token: _token!)));
          }),
          _buildMenu(context, 'Withdraw', Icons.money, () {
            if (_token != null) Navigator.push(context, MaterialPageRoute(builder: (_) => WithdrawListPage(token: _token!)));
          }),
        ],
      ),
    );
  }

  Widget _buildMenu(BuildContext context, String title, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: Colors.blueAccent),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class NovelListPage extends StatefulWidget {
  final String token;
  const NovelListPage({super.key, required this.token});
  @override
  State<NovelListPage> createState() => _NovelListPageState();
}

class _NovelListPageState extends State<NovelListPage> {
  List<dynamic> _novels = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNovels();
  }

  Future<void> _fetchNovels() async {
    final res = await http.get(Uri.parse('https://raw.githubusercontent.com/yadngapain-eng/duniamu-app/main/novels.json'));
    if (res.statusCode == 200) {
      setState(() {
        _novels = jsonDecode(res.body);
        _isLoading = false;
      });
    }
  }

  Future<void> _saveNovels() async {
    final url = Uri.parse('https://api.github.com/repos/yadngapain-eng/duniamu-app/contents/novels.json');
    final fileRes = await http.get(url, headers: {'Authorization': 'token ${widget.token}'});
    final fileData = jsonDecode(fileRes.body);
    
    await http.put(url, headers: {
      'Authorization': 'token ${widget.token}',
      'Content-Type': 'application/json'
    }, body: jsonEncode({
      'message': 'Update novels from Admin App',
      'content': base64Encode(utf8.encode(jsonEncode(_novels))),
      'sha': fileData['sha']
    }));
  }

  void _addNovel() async {
    final titleController = TextEditingController();
    final genreController = TextEditingController();
    final contentController = TextEditingController();
    
    await showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text('Tambah Novel Baru'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Judul Novel')),
            const SizedBox(height: 10),
            TextField(controller: genreController, decoration: const InputDecoration(labelText: 'Genre')),
            const SizedBox(height: 10),
            TextField(controller: contentController, decoration: const InputDecoration(labelText: 'Isi Bab 1'), maxLines: 5),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(onPressed: () async {
          setState(() {
            _novels.add({
              'id': DateTime.now().millisecondsSinceEpoch,
              'title': titleController.text,
              'genre': genreController.text,
              'content': contentController.text,
              'cover': 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?q=80&w=300&auto=format&fit=crop'
            });
          });
          await _saveNovels();
          if (mounted) Navigator.pop(context);
        }, child: const Text('Simpan')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Novel')),
      floatingActionButton: FloatingActionButton(onPressed: _addNovel, child: const Icon(Icons.add)),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
        itemCount: _novels.length,
        itemBuilder: (context, index) {
          final novel = _novels[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            color: const Color(0xFF1E293B),
            child: ListTile(
              leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(novel['cover'] ?? '', width: 40, height: 60, fit: BoxFit.cover, errorBuilder: (c, o, s) => const Icon(Icons.book, size: 40))),
              title: Text(novel['title'] ?? 'Tanpa Judul', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(novel['genre'] ?? '-'),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.redAccent),
                onPressed: () async {
                  showDialog(context: context, builder: (c) => AlertDialog(
                    title: const Text('Hapus Novel?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
                      TextButton(onPressed: () async {
                        Navigator.pop(c);
                        setState(() => _novels.removeAt(index));
                        await _saveNovels();
                      }, child: const Text('Hapus', style: TextStyle(color: Colors.red))),
                    ],
                  ));
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class WithdrawListPage extends StatefulWidget {
  final String token;
  const WithdrawListPage({super.key, required this.token});
  @override
  State<WithdrawListPage> createState() => _WithdrawListPageState();
}

class _WithdrawListPageState extends State<WithdrawListPage> {
  List<dynamic> _withdraws = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchWithdraws();
  }

  Future<void> _fetchWithdraws() async {
    final res = await http.get(Uri.parse('https://raw.githubusercontent.com/yadngapain-eng/duniamu-app/main/withdraws.json'));
    if (res.statusCode == 200) {
      setState(() {
        _withdraws = jsonDecode(res.body);
        _isLoading = false;
      });
    }
  }

  Future<void> _updateStatus(int index, String newStatus) async {
    setState(() { _withdraws[index]['status'] = newStatus; });
    
    final url = Uri.parse('https://api.github.com/repos/yadngapain-eng/duniamu-app/contents/withdraws.json');
    final fileRes = await http.get(url, headers: {'Authorization': 'token ${widget.token}'});
    final fileData = jsonDecode(fileRes.body);
    
    await http.put(url, headers: {
      'Authorization': 'token ${widget.token}',
      'Content-Type': 'application/json'
    }, body: jsonEncode({
      'message': 'Update status WD from Admin App',
      'content': base64Encode(utf8.encode(jsonEncode(_withdraws))),
      'sha': fileData['sha']
    }));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Status diubah menjadi $newStatus')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Permintaan Withdraw')),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : _withdraws.isEmpty 
        ? const Center(child: Text('Belum ada permintaan WD.'))
        : ListView.builder(
        itemCount: _withdraws.length,
        itemBuilder: (context, index) {
          final wd = _withdraws[index];
          Color statusColor = wd['status'] == 'Menunggu' ? Colors.orange : (wd['status'] == 'Diterima' ? Colors.green : Colors.red);
          
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            color: const Color(0xFF1E293B),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(wd['username'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('🪙 ${wd['amount']}', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text('Wallet: ${wd['wallet']}', style: const TextStyle(color: Colors.white70)),
                  Text('Tanggal: ${wd['date']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(20), border: Border.all(color: statusColor)),
                        child: Text(wd['status'], style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      if (wd['status'] == 'Menunggu')
                        Row(
                          children: [
                            IconButton(icon: const Icon(Icons.check_circle, color: Colors.green), onPressed: () => _updateStatus(index, 'Diterima')),
                            IconButton(icon: const Icon(Icons.cancel, color: Colors.red), onPressed: () => _updateStatus(index, 'Ditolak')),
                          ],
                        )
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
