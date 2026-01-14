import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import 'viva_service.dart';

class VivaScreen extends StatefulWidget {
  @override
  _VivaScreenState createState() => _VivaScreenState();
}

class _VivaScreenState extends State<VivaScreen> {
  // Services
  final VivaService _vivaService = VivaService();
  final stt.SpeechToText _speech = stt.SpeechToText();

  // Controllers & State
  final TextEditingController _codeController = TextEditingController();

  bool _isLoading = false;      // Generating questions?
  bool _isListening = false;    // Microphone active?
  bool _isVerifying = false;    // Checking answer?

  String _summary = "";
  List<dynamic> _questions = [];

  // Storage
  Map<int, String> _answers = {}; // Stores spoken text per Question ID
  Map<int, Map<String, dynamic>> _results = {}; // Stores pass/fail per Question ID

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  // Initialize Speech Plugin
  void _initSpeech() async {
    await Permission.microphone.request();
    bool available = await _speech.initialize(
      onError: (val) => print('onError: $val'),
      onStatus: (val) => print('onStatus: $val'),
    );
    if (!available) {
      print("Speech recognition not available");
    }
  }

  // Action: Generate Questions
  void _startViva() async {
    if (_codeController.text.isEmpty) return;

    // Clear previous session
    setState(() {
      _isLoading = true;
      _questions = [];
      _answers = {};
      _results = {};
      _summary = "";
    });

    final result = await _vivaService.generateVivaQuestions(_codeController.text);

    setState(() {
      _isLoading = false;
      _summary = result['analysis_summary'] ?? "";
      _questions = result['questions'] ?? [];
    });
  }

  // Action: Listen to Voice
  void _listen(int qId) async {
    if (!_isListening) {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) {
            setState(() {
              _answers[qId] = val.recognizedWords;
            });
          },
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  // Action: Verify Answer
  void _verify(int qId, String questionText) async {
    final answer = _answers[qId];
    if (answer == null || answer.isEmpty) return;

    setState(() => _isVerifying = true);

    final result = await _vivaService.verifyAnswer(
        _codeController.text, questionText, answer);

    setState(() {
      _isVerifying = false;
      _results[qId] = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("VeriLearn Viva Defense"),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // --- 1. CODE INPUT SECTION ---
          ExpansionTile(
            title: Text("Student Submission", style: TextStyle(fontWeight: FontWeight.bold)),
            initiallyExpanded: true,
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _codeController,
                      maxLines: 5,
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                      decoration: InputDecoration(
                        hintText: "Paste your code here...",
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.grey[100],
                      ),
                    ),
                    SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _startViva,
                      icon: _isLoading
                        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Icon(Icons.psychology),
                      label: Text(_isLoading ? "Professor is analyzing..." : "Start Defense Viva"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigoAccent,
                        foregroundColor: Colors.white,
                        minimumSize: Size(double.infinity, 45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (_summary.isNotEmpty)
            Container(
              width: double.infinity,
              color: Colors.indigo[50],
              padding: EdgeInsets.all(12),
              child: Text("📝 Summary: $_summary", style: TextStyle(fontStyle: FontStyle.italic)),
            ),

          // --- 2. QUESTIONS LIST ---
          Expanded(
            child: _questions.isEmpty
              ? Center(child: Text("Ready to defend your code?", style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: EdgeInsets.only(bottom: 50),
                  itemCount: _questions.length,
                  itemBuilder: (context, index) {
                    final q = _questions[index];
                    final qId = q['id'];
                    final answerText = _answers[qId] ?? "Tap mic to explain...";

                    // Verification Result Data
                    final result = _results[qId];
                    final bool? isCorrect = result?['is_correct'];

                    // Dynamic Color Logic
                    Color cardColor = Colors.white;
                    if (isCorrect == true) cardColor = Colors.green[50]!;
                    if (isCorrect == false) cardColor = Colors.red[50]!;

                    return Card(
                      color: cardColor,
                      elevation: 3,
                      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Question Header
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  backgroundColor: Colors.indigo,
                                  radius: 12,
                                  child: Text("${index + 1}", style: TextStyle(fontSize: 12, color: Colors.white)),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(q['text'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),

                            // Answer Box
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300)
                              ),
                              child: Text(
                                answerText,
                                style: TextStyle(
                                  color: _answers[qId] == null ? Colors.grey : Colors.black87
                                ),
                              ),
                            ),

                            SizedBox(height: 12),

                            // Controls Row
                            Row(
                              children: [
                                // Mic Button
                                FloatingActionButton.small(
                                  heroTag: "mic_$qId",
                                  backgroundColor: _isListening ? Colors.red : Colors.blueGrey,
                                  child: Icon(_isListening ? Icons.stop : Icons.mic),
                                  onPressed: () => _listen(qId),
                                ),
                                Spacer(),

                                // Verify Button (Hidden if already verified)
                                if (result == null && _answers[qId] != null)
                                  ElevatedButton.icon(
                                    icon: Icon(Icons.check_circle_outline, size: 18),
                                    label: Text("Verify Answer"),
                                    onPressed: _isVerifying ? null : () => _verify(qId, q['text']),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                  ),
                              ],
                            ),

                            // Feedback Display (Only shows after verification)
                            if (result != null) ...[
                              Divider(height: 20),
                              Row(
                                children: [
                                  Icon(
                                    isCorrect! ? Icons.verified : Icons.error_outline,
                                    color: isCorrect ? Colors.green[700] : Colors.red[700],
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isCorrect ? "PASSED (${result['score']}%)" : "FAILED (${result['score']}%)",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: isCorrect ? Colors.green[800] : Colors.red[800]
                                          )
                                        ),
                                        Text(
                                          result['feedback'] ?? "",
                                          style: TextStyle(fontSize: 12, color: Colors.black87),
                                        ),
                                      ],
                                    ),
                                  )
                                ],
                              )
                            ]
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}