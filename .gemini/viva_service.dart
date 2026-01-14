import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';

class VivaService {
  // ⚠️ ACTION REQUIRED: Replace with your actual Gemini API Key
  static const String _apiKey = 'AIzaSyDcGjmARuIacXTttKoiFl-zNZ9mw6I5gBk';

  // Helper to initialize the model
  GenerativeModel _getModel() {
    return GenerativeModel(
      model: 'gemini-1.5-pro', // Using Pro for better logic reasoning
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json', // Force structured output
      ),
    );
  }

  // Function 1: Generate Questions from Code
  Future<Map<String, dynamic>> generateVivaQuestions(String studentCode) async {
    final model = _getModel();

    final String prompt = '''
    Role: You are a strict Computer Science Professor.
    Task: Analyze the following code logic and generate 3 specific probing questions to test if the student truly understands it.

    Rules:
    1. Do not ask generic questions like "What does this do?".
    2. Focus on "Why" specific logic was used.
    3. Focus on edge cases.

    Input Code:
    $studentCode

    Output Schema (JSON):
    {
      "analysis_summary": "One sentence summary",
      "questions": [
        {"id": 1, "text": "Question text...", "focus": "Logic"},
        {"id": 2, "text": "Question text...", "focus": "Syntax"},
        {"id": 3, "text": "Question text...", "focus": "Design"}
      ]
    }
    ''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      return _cleanAndParseJson(response.text);
    } catch (e) {
      print("Error generating questions: $e");
      return {
        "analysis_summary": "Error analyzing code. Please try again.",
        "questions": []
      };
    }
  }

  // Function 2: Verify the Student's Answer
  Future<Map<String, dynamic>> verifyAnswer(
      String code, String question, String studentAnswer) async {
    final model = _getModel();

    final String prompt = '''
    Role: You are a strict Technical Interviewer.

    Context:
    1. STUDENT CODE:
    $code

    2. QUESTION ASKED:
    $question

    3. STUDENT'S SPOKEN ANSWER:
    $studentAnswer

    Task: Evaluate the student's answer. Does it correctly explain the logic in the code provided?

    Output JSON:
    {
      "is_correct": boolean,
      "score": integer, // 0 to 100
      "feedback": "One sentence explanation of why they passed or failed."
    }
    ''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      return _cleanAndParseJson(response.text);
    } catch (e) {
      print("Error verifying answer: $e");
      return {"is_correct": false, "score": 0, "feedback": "System Error"};
    }
  }

  // Helper to handle JSON cleaning (removes Markdown backticks if present)
  Map<String, dynamic> _cleanAndParseJson(String? text) {
    if (text == null) return {};
    String clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
    return jsonDecode(clean);
  }
}