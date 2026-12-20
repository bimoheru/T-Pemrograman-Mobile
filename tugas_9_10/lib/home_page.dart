import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  const new({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _tugasController = TextEditingController();

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _todoStream;
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    final user = _auth.currentUser;
    if (user != null) {
      _todoStream = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('todo')
          .orderBy('createdAt', descending: true)
          .snapshots();
    }
  }

  void _showMessage(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade700 : null,
        ),
      );
  }

  String _getFirestoreErrorMessage(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Akses Firestore ditolak (permission-denied). Periksa Firestore Rules di Firebase Console.';
        case 'not-found':
          return 'Database Firestore belum dibuat di Firebase Console.';
        case 'unavailable':
          return 'Tidak dapat terhubung ke Firestore. Periksa koneksi internet Anda.';
        default:
          return error.message ?? 'Firestore error (${error.code})';
      }
    }
    return 'Terjadi kesalahan: $error';
  }

  Future<void> _tambahTugas() async {
    final user = _auth.currentUser;
    final task = _tugasController.text.trim();

    if (user == null) {
      _showMessage('Sesi login tidak ditemukan. Silakan login ulang.');
      return;
    }

    if (task.isEmpty) {
      _showMessage('Tugas tidak boleh kosong.');
      return;
    }

    setState(() => _isAdding = true);
    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('todo')
          .add({
            'task': task,
            'isDone': false,
            'createdAt': Timestamp.now(),
          });
      _tugasController.clear();
    } catch (e) {
      _showMessage('Gagal menambah tugas: ${_getFirestoreErrorMessage(e)}');
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  Future<void> _toggleTugas(
    DocumentReference<Map<String, dynamic>> ref,
    bool isDone,
  ) async {
    try {
      await ref.update({'isDone': isDone});
    } catch (e) {
      _showMessage(
        'Gagal memperbarui status tugas: ${_getFirestoreErrorMessage(e)}',
      );
    }
  }

  Future<void> _hapusTugas(DocumentReference<Map<String, dynamic>> ref) async {
    try {
      await ref.delete();
    } catch (e) {
      _showMessage('Gagal menghapus tugas: ${_getFirestoreErrorMessage(e)}');
    }
  }

  @override
  void dispose() {
    _tugasController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Daftar Tugas'),
        leading: Icon(Icons.assignment),
        actions: [
          IconButton(
            onPressed: () => _auth.signOut(),
            icon: Icon(Icons.logout),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(15),
        child: Column(
          mainAxisAlignment: .center,
          children: [
            Text('Masukkan Tugas : '),
            SizedBox(height: 10),
            Card(
              color: const Color.fromARGB(255, 255, 255, 255),
              child: Padding(
                padding: EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tugasController,
                        onSubmitted: (_) {
                          if (!_isAdding) _tambahTugas();
                        },
                        decoration: InputDecoration(
                          hintText: 'Masukan Tugas ...',
                          prefixIcon: Icon(Icons.edit),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _isAdding ? null : _tambahTugas,
                      icon: Icon(Icons.add_circle),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 10),
            Text('Daftar Tugas'),
            SizedBox(height: 10),
            Expanded(
              child: _todoStream == null
                  ? Center(
                      child: Text(
                        'Sesi login tidak ditemukan. Silakan login ulang.',
                      ),
                    )
                  : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _todoStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                _getFirestoreErrorMessage(snapshot.error!),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.red.shade700),
                              ),
                            ),
                          );
                        }
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Center(child: CircularProgressIndicator());
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(child: Text('Tugas kosong'));
                        }
                        final docs = snapshot.data!.docs;
                        return ListView.builder(
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final doc = docs[index];
                            final task = doc.data()['task']?.toString() ?? '';
                            final isDone = doc.data()['isDone'] == true;
                            return Card(
                              child: ListTile(
                                leading: Checkbox(
                                  value: isDone,
                                  onChanged: (value) {
                                    if (value != null) {
                                      _toggleTugas(doc.reference, value);
                                    }
                                  },
                                ),
                                title: Text(
                                  task,
                                  style: TextStyle(
                                    decoration: isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: isDone ? Colors.grey : null,
                                  ),
                                ),
                                trailing: IconButton(
                                  onPressed: () => _hapusTugas(doc.reference),
                                  icon: Icon(Icons.delete),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}