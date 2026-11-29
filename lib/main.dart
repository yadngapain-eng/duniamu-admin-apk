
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
          _buildMenu(context, 'AI Agent', Icons.smart_toy, () {
            if (_token != null) Navigator.push(context, MaterialPageRoute(builder: (_) => AIAgentPage(token: _token!)));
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

// --- AI AGENT PAGE ---
class AIAgentPage extends StatefulWidget {
  final String token;
  const AIAgentPage({super.key, required this.token});
  @override
  State<AIAgentPage> createState() => _AIAgentPageState();
}

class _AIAgentPageState extends State<AIAgentPage> {
  final _promptController = TextEditingController();
  String _chatLog = "Halo Admin! Saya adalah AI Agent. Ketik perintah seperti:\n- 'Tampilkan daftar novel'\n- 'Hapus novel Rahasia Bintang'\n- 'Tambah novel baru...'";
  bool _isLoading = false;
  
  // DOUBLE BASE64 TOKEN
  String _encodedToken = "WjNOclh6a3pVbWxyVVhkaVZEWnpkMWw0WlZReE5UbENWMGRrZVdJelJsbGpVRUY0ZHpCdVZVUjViVnBVVG5vNE5uWnFXbWRyWlhrPQ==";
  String get _groqToken {
    // Decode 2 kali untuk mendapatkan token asli
    String step1 = utf8.decode(base64Decode(_encodedToken));
    return utf8.decode(base64Decode(step1));
  }

  Future<void> _processCommand() async {
    if (_promptController.text.isEmpty) return;
    String userMsg = _promptController.text;
    setState(() {
      _isLoading = true;
      _chatLog += "\n\n🧑 Admin: $userMsg";
      _promptController.clear();
    });

    try {
      final res = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $_groqToken',
          'Content-Type': 'application/json'
        },
        body: jsonEncode({
          "model": "llama3-70b-8192", 
          "messages": [
            {
              "role": "system", 
              "content": "Kamu adalah Admin AI. Balas HANYA dengan JSON murni. "
                         "Format: {\"action\": \"list_novels\"} ATAU "
                         "{\"action\": \"delete_novel\", \"title\": \"judul\"} ATAU "
                         "{\"action\": \"add_novel\", \"title\": \"judul\", \"genre\": \"genre\", \"content\": \"sinopsis\"} ATAU "
                         "{\"action\": \"chat\", \"reply\": \"jawaban\"}."
            },
            {"role": "user", "content": userMsg}
          ]
        }),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        String aiReply = data['choices'][0]['message']['content'];
        aiReply = aiReply.replaceAll('```json', '').replaceAll('```', '').trim();
        
        Map<String, dynamic> command = jsonDecode(aiReply);
        String action = command['action'];

        if (action == 'list_novels') {
          final nRes = await http.get(Uri.parse('https://raw.githubusercontent.com/yadngapain-eng/duniamu-app/main/novels.json'));
          final novels = jsonDecode(nRes.body) as List;
          String listStr = novels.map((n) => "- ${n['title']} (${n['genre']})".toString()).join("\n");
          setState(() { _chatLog += "\n\n🤖 AI: Berikut daftar novel:\n$listStr"; });
        } 
        else if (action == 'delete_novel') {
          String titleToDelete = command['title'].toString().toLowerCase();
          final url = Uri.parse('https://api.github.com/repos/yadngapain-eng/duniamu-app/contents/novels.json');
          final fileRes = await http.get(url, headers: {'Authorization': 'token ${widget.token}'});
          final fileData = jsonDecode(fileRes.body);
          List novels = jsonDecode(utf8.decode(base64Decode(fileData['content'])));
          
          int initialLength = novels.length;
          novels.removeWhere((n) => n['title'].toString().toLowerCase().contains(titleToDelete));
          
          if (novels.length == initialLength) {
             setState(() { _chatLog += "\n\n🤖 AI: Novel '$titleToDelete' tidak ditemukan."; });
          } else {
            await http.put(url, headers: {
              'Authorization': 'token ${widget.token}',
              'Content-Type': 'application/json'
            }, body: jsonEncode({
              'message': 'AI Agent: Hapus novel',
              'content': base64Encode(utf8.encode(jsonEncode(novels))),
              'sha': fileData['sha']
            }));
            setState(() { _chatLog += "\n\n🤖 AI: Novel '$titleToDelete' berhasil dihapus."; });
          }
        }
        else if (action == 'add_novel') {
          final url = Uri.parse('https://api.github.com/repos/yadngapain-eng/duniamu-app/contents/novels.json');
          final fileRes = await http.get(url, headers: {'Authorization': 'token ${widget.token}'});
          final fileData = jsonDecode(fileRes.body);
          List novels = jsonDecode(utf8.decode(base64Decode(fileData['content'])));
          
          novels.add({
            'id': DateTime.now().millisecondsSinceEpoch,
            'title': command['title'],
            'genre': command['genre'],
            'content': command['content'] ?? 'Sinopsis belum tersedia.',
            'cover': 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?q=80&w=300&auto=format&fit=crop'
          });
          
          await http.put(url, headers: {
            'Authorization': 'token ${widget.token}',
            'Content-Type': 'application/json'
          }, body: jsonEncode({
            'message': 'AI Agent: Tambah novel',
            'content': base64Encode(utf8.encode(jsonEncode(novels))),
            'sha': fileData['sha']
          }));
          setState(() { _chatLog += "\n\n🤖 AI: Novel '${command['title']}' berhasil ditambahkan!"; });
        }
        else {
          setState(() { _chatLog += "\n\n🤖 AI: ${command['reply']}"; });
        }
      } else {
        setState(() { _chatLog += "\n\n❌ Error: ${res.body}"; });
      }
    } catch (e) {
      setState(() { _chatLog += "\n\n❌ Gagal: $e"; });
    }
    setState(() { _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Agent Control')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Text(_chatLog, style: const TextStyle(fontSize: 14, height: 1.5)),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(color: Color(0xFF1E293B)),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promptController,
                    decoration: const InputDecoration(hintText: 'Ketik perintah...', border: OutlineInputBorder(), filled: true, fillColor: Color(0xFF0B1120)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isLoading ? const CircularProgressIndicator() : const Icon(Icons.send, color: Colors.blueAccent, size: 30),
                  onPressed: _isLoading ? null : _processCommand,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- NOVEL LIST PAGE ---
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
  void initState() { super.initState(); _fetchNovels(); }

  Future<void> _fetchNovels() async {
    final res = await http.get(Uri.parse('https://raw.githubusercontent.com/yadngapain-eng/duniamu-app/main/novels.json'));
    if (res.statusCode == 200) setState(() { _novels = jsonDecode(res.body); _isLoading = false; });
  }

  Future<void> _saveNovels() async {
    final url = Uri.parse('https://api.github.com/repos/yadngapain-eng/duniamu-app/contents/novels.json');
    final fileRes = await http.get(url, headers: {'Authorization': 'token ${widget.token}'});
    final fileData = jsonDecode(fileRes.body);
    await http.put(url, headers: {'Authorization': 'token ${widget.token}', 'Content-Type': 'application/json'}, body: jsonEncode({
      'message': 'Update novels', 'content': base64Encode(utf8.encode(jsonEncode(_novels))), 'sha': fileData['sha']
    }));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Novel')),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
        itemCount: _novels.length,
        itemBuilder: (context, index) {
          final novel = _novels[index];
          return Card(
            color: const Color(0xFF1E293B),
            child: ListTile(
              title: Text(novel['title'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(novel['genre'] ?? '-'),
              trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () async {
                setState(() => _novels.removeAt(index));
                await _saveNovels();
              }),
            ),
          );
        },
      ),
    );
  }
}

// --- WITHDRAW PAGE ---
class WithdrawListPage extends StatelessWidget {
  final String token;
  const WithdrawListPage({super.key, required this.token});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Withdraw')),
      body: FutureBuilder(
        future: http.get(Uri.parse('https://raw.githubusercontent.com/yadngapain-eng/duniamu-app/main/withdraws.json')),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final data = jsonDecode(snapshot.data!.body);
          if (data.isEmpty) return const Center(child: Text('Belum ada WD.'));
          return ListView.builder(itemCount: data.length, itemBuilder: (context, i) {
             return ListTile(title: Text('${data[i]['username']} - 🪙 ${data[i]['amount']}'), subtitle: Text(data[i]['status']));
          });
        },
      ),
    );
  }
}
