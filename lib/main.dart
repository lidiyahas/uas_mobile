import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

late List<CameraDescription> cameras;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cameras = await availableCameras();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Data Mahasiswa',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1565C0),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1565C0),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF5F7FA),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFDDE3EE)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF1565C0), width: 1.5),
          ),
          labelStyle: const TextStyle(color: Color(0xFF6B7280)),
        ),
        useMaterial3: false,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final String apiUrl = "https://asnawi.web.id/mhsapi/";

  final TextEditingController npmController = TextEditingController();
  final TextEditingController namaController = TextEditingController();

  CameraController? cameraController;

  XFile? fotoHasil;
  Uint8List? fotoPreview;

  List mahasiswa = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    initCamera();
    getMahasiswa();
  }

  Future<void> initCamera() async {
    try {
      if (cameras.isEmpty) return;
      cameraController = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await cameraController!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("Camera Error: $e");
    }
  }

  Future<void> getMahasiswa() async {
    try {
      final response = await http.get(Uri.parse(apiUrl));
      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        setState(() {
          mahasiswa = jsonData["data"];
        });
      }
    } catch (e) {
      debugPrint("GET Error: $e");
    }
  }

  Future<void> ambilFoto() async {
    try {
      if (cameraController == null || !cameraController!.value.isInitialized) return;
      final file = await cameraController!.takePicture();
      final bytes = await file.readAsBytes();
      setState(() {
        fotoHasil = file;
        fotoPreview = bytes;
      });
    } catch (e) {
      debugPrint("Take Photo Error: $e");
    }
  }

  Future<void> simpanData() async {
    if (npmController.text.isEmpty || namaController.text.isEmpty || fotoHasil == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lengkapi NPM, Nama, dan Foto")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final bytes = await fotoHasil!.readAsBytes();
      final fotoBase64 = base64Encode(bytes);

      final body = {
        "npm": npmController.text,
        "nama": namaController.text,
        "foto": fotoBase64,
      };

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Data berhasil disimpan")),
        );
        npmController.clear();
        namaController.clear();
        setState(() {
          fotoHasil = null;
          fotoPreview = null;
        });
        getMahasiswa();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal : ${response.body}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error : $e")),
      );
    }

    setState(() => loading = false);
  }

  @override
  void dispose() {
    cameraController?.dispose();
    npmController.dispose();
    namaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cameraReady =
        cameraController != null && cameraController!.value.isInitialized;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Data Mahasiswa",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Input Data",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1565C0),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: npmController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "NPM",
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: namaController,
              decoration: const InputDecoration(
                labelText: "Nama",
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              "Foto",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1565C0),
              ),
            ),
            const SizedBox(height: 12),

            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 200,
                  width: 200,
                  child: cameraReady
                      ? FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: cameraController!.value.previewSize!.height,
                            height: cameraController!.value.previewSize!.width,
                            child: CameraPreview(cameraController!),
                          ),
                        )
                      : const Center(child: CircularProgressIndicator()),
                ),
              ),
            ),

            ElevatedButton.icon(
              onPressed: ambilFoto,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text("Ambil Foto"),
            ),

            if (fotoPreview != null) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  fotoPreview!,
                  height: 200,
                  width: 200,
                ),
              ),
            ],

            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: loading ? null : simpanData,
              icon: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_as),
              label: Text(loading ? "Menyimpan..." : "Simpan Data"),
            ),

            const SizedBox(height: 32),

            Row(
              children: [
                const Icon(Icons.people_alt_outlined, color: Color(0xFF1565C0)),
                const SizedBox(width: 8),
                const Text(
                  "Daftar Mahasiswa",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1565C0),
                  ),
                ),
                const Spacer(),
                Text(
                  "${mahasiswa.length} mahasiswa",
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: mahasiswa.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final mhs = mahasiswa[index];
                final fotoUrl = "$apiUrl${mhs["foto"]}";

                return Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        fotoUrl,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8EEF9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.person,
                            color: Color(0xFF1565C0),
                            size: 32,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 16),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mhs["nama"].toString(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A2E),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mhs["npm"].toString(),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}