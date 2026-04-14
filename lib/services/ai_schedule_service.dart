import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/schedule_analysis.dart';
import '../models/task_model.dart';

class AiScheduleService extends ChangeNotifier{

  ScheduleAnalysis? _currentAnalysis;
  bool _isLoading = false;
  String? _errorMessage;

  // the variables with the prefix which is it is being read as private and i just mainly convert it to public by using get

  ScheduleAnalysis? get currentAnalysis => _currentAnalysis;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  final String _apiKey = '';

  Future<void> analyzeSchedule(List<TaskModel> tasks) async {
    if (_apiKey.isEmpty || tasks.isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try{
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      final tasksJson = jsonEncode(tasks.map((t) => t.toJson()).toList());

      final prompt =
          '''
          You are an expert student scheduling assistant. The user has provided the following tasks for their day in JSON format $tasksJson
          
          
          
          Please provide exactly 4 sections of markdown text:
          
          CRITICAL INSTRUCTIONS:
            - DO NOT display the task IDs (e.g., 96a22705...).
            - ONLY use the task 'title' to identify tasks.
            - Use **bold text** for task titles.
            - Make the 'Recommended Schedule' look like a clean timeline.
            - For the time don't use military time and only 12 hours time.
          
          1. ### Detected Conflicts
          List any scheduling conflicts
          2. ### Ranked Tasks
          Rank with tasks need attention first
          3. ### Recommended Schedule
          Provide a revised daily timeline view adjusting the task time.
          4. ### Explanation
          Explain why this Recommendation was made.
          ''';

      final content = [Content.text(prompt)];

      final response = await model.generateContent(content);

      _currentAnalysis = _parseResponse(response.text ?? '');
    } catch(e) {
      _errorMessage = 'Failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ScheduleAnalysis _parseResponse(String fullText) {
    String conflicts = "",
        rankedTasks = "",
        recommendedSchedule = "",
        explanation = "";

    final sections = fullText.split('### ');

    for (var section in sections) {
      if (section.startsWith('Detected Conflicts'))
        conflicts = section.replaceFirst ('Detected Conflicts', '').trim();
      else if (section.startsWith('Ranked Tasks'))
        rankedTasks = section.replaceFirst('Ranked Tasks', '').trim();
      else if (section.startsWith('Recommended Schedule'))
        recommendedSchedule = section
          .replaceFirst('Recommended Schedule', '')
          .trim();
      else if (section.startsWith('Explanation'))
        explanation = section.replaceFirst('Explanation', '').trim();
      
    }
    
    return ScheduleAnalysis(
        conflicts: conflicts,
        rankedTasks: rankedTasks,
        recommendedSchedule: recommendedSchedule,
        explanation: explanation,
    );
  }
}