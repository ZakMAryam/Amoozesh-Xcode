//
//  QuizBrain.swift
//  Amoozesh
//
//  The questions, score and saved progress shared by every quiz.
//

import Foundation

enum Quiz {
    case vocabulary
    case grammar
    case communication

    /// Name of the JSON file holding the questions.
    var resourceName: String {
        switch self {
        case .vocabulary: return "vocabulary"
        case .grammar: return "grammar"
        case .communication: return "communication"
        }
    }

    /// UserDefaults key. Changing one loses learners' saved progress.
    var progressKey: String {
        switch self {
        case .vocabulary: return "VocabularyQuizProgress"
        case .grammar: return "GrammarQuizProgress"
        case .communication: return "CommunicationQuizProgress"
        }
    }
}

struct Question: Codable {
    let question: String
    var answers: [String]
    let correctAnswer: String
}

struct QuizBrain {
    let questions: [Question]
    private(set) var questionNumber = 0
    private(set) var score = 0

    private let progressKey: String
    private let defaults: UserDefaults

    init(quiz: Quiz, bundle: Bundle = .main, defaults: UserDefaults = .standard) {
        var questions: [Question] = []
        if let url = bundle.url(forResource: quiz.resourceName, withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Question].self, from: data) {
            questions = decoded
        }
        self.init(questions: questions, progressKey: quiz.progressKey, defaults: defaults)
    }

    init(questions: [Question], progressKey: String, defaults: UserDefaults) {
        self.questions = questions.map { question in
            var question = question
            question.answers.shuffle()
            return question
        }
        self.progressKey = progressKey
        self.defaults = defaults

        // Ignore saved progress that no longer fits, e.g. after an update shortens the quiz.
        if let saved = defaults.dictionary(forKey: progressKey),
           let questionNumber = saved["questionNumber"] as? Int,
           let score = saved["score"] as? Int,
           questions.indices.contains(questionNumber),
           (0...questionNumber).contains(score) {
            self.questionNumber = questionNumber
            self.score = score
        }
    }

    /// `nil` once every question has been answered, or if there are no questions.
    var currentQuestion: Question? {
        questions.indices.contains(questionNumber) ? questions[questionNumber] : nil
    }

    var isFinished: Bool {
        currentQuestion == nil
    }

    var progress: Float {
        questions.isEmpty ? 0 : Float(questionNumber) / Float(questions.count)
    }

    /// Scores the answer, moves to the next question and saves, all in one step,
    /// so leaving the quiz right after answering can't count a question twice.
    mutating func submit(_ answer: String) {
        guard let question = currentQuestion else { return }
        if answer == question.correctAnswer {
            score += 1
        }
        questionNumber += 1
        saveProgress()
    }

    mutating func restart() {
        questionNumber = 0
        score = 0
        saveProgress()
    }

    private func saveProgress() {
        // A finished quiz starts from the beginning next time.
        let progress = [
            "questionNumber": isFinished ? 0 : questionNumber,
            "score": isFinished ? 0 : score
        ]
        defaults.set(progress, forKey: progressKey)
    }
}
