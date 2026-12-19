//
//  LearningSessionFeatureTests.swift
//  JohnsonAppTests
//

import ComposableArchitecture
import Foundation
import Testing

@testable import JohnsonApp

@MainActor
struct LearningSessionFeatureTests {

    private static let term = Term(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        termText: "apple",
        translation: "яблуко",
        termLanguage: .english,
        translationLanguage: .ukrainian
    )

    private static func exercise(_ type: ExerciseType) -> Exercise {
        Exercise(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            term: term,
            type: type,
            prompt: type == .multipleChoice || type == .writeTerm ? term.translation : term.termText,
            targetAnswer: type == .writeTranslation ? term.translation : term.termText,
            options: type == .multipleChoice ? ["apple", "banana", "cat", "dog"] : nil
        )
    }

    @Test
    func writeTranslationSpeaksTermWhenExerciseAppears() async {
        var spokenText: String?
        var spokenLanguage: Language?
        let store = TestStore(
            initialState: LearningSessionFeature.State(
                exercises: [Self.exercise(.writeTranslation)]
            )
        ) {
            LearningSessionFeature()
        } withDependencies: {
            $0.speechClient.speak = { text, language in
                spokenText = text
                spokenLanguage = language
            }
        }

        await store.send(.exerciseAppeared)

        #expect(spokenText == "apple")
        #expect(spokenLanguage == .english)
    }

    @Test
    func writeTranslationCanReplayTermAudio() async {
        var spokenText: String?
        let store = TestStore(
            initialState: LearningSessionFeature.State(
                exercises: [Self.exercise(.writeTranslation)]
            )
        ) {
            LearningSessionFeature()
        } withDependencies: {
            $0.speechClient.speak = { text, _ in spokenText = text }
        }

        await store.send(.playPromptAudio)

        #expect(spokenText == "apple")
    }

    @Test
    func writeTermDoesNotPlayPromptAudio() async {
        var speakCalled = false
        let store = TestStore(
            initialState: LearningSessionFeature.State(
                exercises: [Self.exercise(.writeTerm)]
            )
        ) {
            LearningSessionFeature()
        } withDependencies: {
            $0.speechClient.speak = { _, _ in speakCalled = true }
        }

        await store.send(.exerciseAppeared)

        #expect(!speakCalled)
    }

    @Test
    func multipleChoiceDoesNotPlayAudioWhenExerciseAppears() async {
        var speakCalled = false
        let store = TestStore(
            initialState: LearningSessionFeature.State(
                exercises: [Self.exercise(.multipleChoice)]
            )
        ) {
            LearningSessionFeature()
        } withDependencies: {
            $0.speechClient.speak = { _, _ in speakCalled = true }
        }

        await store.send(.exerciseAppeared)

        #expect(!speakCalled)
    }

    @Test
    func multipleChoiceOptionPlaysOnlyAfterTap() async {
        var spokenText: String?
        var spokenLanguage: Language?
        let store = TestStore(
            initialState: LearningSessionFeature.State(
                exercises: [Self.exercise(.multipleChoice)]
            )
        ) {
            LearningSessionFeature()
        } withDependencies: {
            $0.speechClient.speak = { text, language in
                spokenText = text
                spokenLanguage = language
            }
        }

        await store.send(.playOptionAudio("banana"))

        #expect(spokenText == "banana")
        #expect(spokenLanguage == .english)
        #expect(store.state.selectedOption == nil)
    }
}
