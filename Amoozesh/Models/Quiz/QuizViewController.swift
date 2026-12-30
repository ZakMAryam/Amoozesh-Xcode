//
//  QuizViewController.swift
//  Amoozesh
//
//  The screen shared by every quiz. Subclasses choose the quiz and its color.
//

import UIKit

class QuizViewController: UIViewController {

    @IBOutlet weak var scoreLabel: UILabel!
    @IBOutlet weak var questionLabel: UILabel!
    @IBOutlet weak var choice1: UIButton!
    @IBOutlet weak var choice2: UIButton!
    @IBOutlet weak var choice3: UIButton!
    @IBOutlet weak var progressBar: UIProgressView!

    var quiz: Quiz { fatalError("Subclasses must override quiz") }
    var accentColor: UIColor { fatalError("Subclasses must override accentColor") }

    private lazy var quizBrain = QuizBrain(quiz: quiz)
    private var choices: [UIButton] { [choice1, choice2, choice3] }

    /// Set while the answer is being shown; taps on the choices are ignored until it ends.
    private var feedbackTimer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupBackButton()
        updateUI()
    }

    private func setupBackButton() {
        let backButton = UIBarButtonItem(image: UIImage(systemName: "chevron.left"), style: .plain, target: self, action: #selector(backButtonPressed))
        backButton.tintColor = accentColor
        navigationItem.leftBarButtonItem = backButton
    }

    @objc private func backButtonPressed() {
        close()
    }

    private func close() {
        feedbackTimer?.invalidate()
        feedbackTimer = nil
        dismiss(animated: true)
    }

    @IBAction func buttonPressed(_ sender: UIButton) {
        guard feedbackTimer == nil,
              let question = quizBrain.currentQuestion,
              let index = choices.firstIndex(of: sender),
              question.answers.indices.contains(index) else { return }

        let answer = question.answers[index]
        let isCorrect = answer == question.correctAnswer
        quizBrain.submit(answer)

        // Always show the right answer, and leave longer to read it after a mistake.
        for (button, choice) in zip(choices, question.answers) where choice == question.correctAnswer {
            button.backgroundColor = accentColor
        }
        if !isCorrect {
            sender.backgroundColor = .systemRed
        }
        updateScore()

        feedbackTimer = Timer.scheduledTimer(withTimeInterval: isCorrect ? 0.6 : 1.8, repeats: false) { [weak self] _ in
            self?.feedbackEnded()
        }
    }

    private func feedbackEnded() {
        feedbackTimer = nil
        if quizBrain.isFinished {
            showResult()
        } else {
            updateUI()
        }
    }

    private func showResult() {
        let alert = UIAlertController(
            title: "Quiz complete",
            message: "You got \(quizBrain.score) out of \(quizBrain.questions.count) right.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Try again", style: .default) { [weak self] _ in
            self?.restart()
        })
        alert.addAction(UIAlertAction(title: "Home", style: .cancel) { [weak self] _ in
            self?.close()
        })
        present(alert, animated: true)
    }

    @IBAction func resetButtonPressed(_ sender: UIButton) {
        restart()
    }

    private func restart() {
        feedbackTimer?.invalidate()
        feedbackTimer = nil
        quizBrain.restart()
        updateUI()
    }

    private func updateUI() {
        let question = quizBrain.currentQuestion
        let answers = question?.answers ?? []
        questionLabel.text = question?.question ?? "No question available"

        for (index, button) in choices.enumerated() {
            button.isHidden = !answers.indices.contains(index)
            button.setTitle(button.isHidden ? nil : answers[index], for: .normal)
            button.backgroundColor = .clear
        }
        updateScore()
    }

    private func updateScore() {
        scoreLabel.text = "Score \(quizBrain.score) / \(quizBrain.questions.count)"
        progressBar.progress = quizBrain.progress
    }
}
