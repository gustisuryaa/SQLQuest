import SwiftUI

// MARK: - Chat Message

struct ChatMessage: Identifiable {
    let id      = UUID()
    let role    : String   // "user" | "assistant"
    let content : String
    var isError : Bool = false
    var trace: [[String]]?
}

// MARK: - AI Context
// Passed from the rest of the app so the AI can give contextual advice.

struct AIContext {
    var multi: MultiTableViewModel?
    var activeJoin       : JoinType? = nil
    var lastFailedQuest  : Quest?    = nil
}

// MARK: - AITutorViewModel

@MainActor
final class AITutorViewModel: ObservableObject {

    @Published var messages   : [ChatMessage] = []
    @Published var inputText  : String = ""
    @Published var isLoading  : Bool   = false
    @Published var apiKey     : String = ""
    @Published var showKeyEntry: Bool  = false

    // Context injected from parent views
    @Published var context: AIContext = AIContext()

    private var pendingReview: Quest?
    private var scenarioIndex = 0
    private var pendingScenario: (answer: JoinType, reason: String)?

    // MARK: - System Prompt

    private var systemPrompt: String {
        var ctx = ""
        if let join = context.activeJoin {
            ctx += " The user is currently exploring \(join.rawValue) in the Exploration tab."
        }
        if let multi = context.multi {
            ctx += " Current three-table example: \(multi.generatedSQL) \(multi.insightText)"
        }
        if let quest = context.lastFailedQuest {
            ctx += " The user just failed the quest titled '\(quest.title)' which required a \(quest.correctJoin.rawValue). Scenario: \(quest.scenario) Hint: \(quest.hint)"
        }
        return """
        You are SQLQuest AI, an expert SQL tutor embedded inside a visual, gamified iOS learning app called SQLQuest.
        Your sole purpose is to teach SQL JOIN concepts clearly, concisely, and engagingly.
        \(ctx)

        Guidelines:
        - Keep responses SHORT (2-4 sentences max for simple questions, up to 8 for complex ones).
        - Use analogies and real-world metaphors to explain abstract JOIN behavior.
        - When relevant, use a fenced sql code block for SQL examples.
        - If the user failed a quest, proactively explain their misconception and guide them toward the right mental model.
        - If asked to generate a custom scenario, give a short real-world problem with explicit table order. Wait for an attempted answer before explaining the solution.
        - Never reveal quest answers directly — guide with Socratic questions.
        - Be encouraging, not condescending. Treat the user as a capable beginner.
        """
    }

    // MARK: - Quick Prompt Suggestions (shown when chat is empty)

    let suggestions: [(icon: String, label: String, prompt: String)] = [
        ("lightbulb.fill",         "Explain INNER JOIN",  "Can you explain INNER JOIN using a real-world analogy?"),
        ("questionmark.circle",    "LEFT vs RIGHT",       "What's the actual difference between LEFT JOIN and RIGHT JOIN? When do I use each?"),
        ("tablecells.badge.ellipsis", "Generate a scenario", "Generate a custom real-world scenario where I need to choose the right JOIN type."),
        ("exclamationmark.triangle", "Why did I fail?",   "I just got a question wrong. Can you help me understand my mistake?"),
        ("list.bullet.clipboard",  "NULL explained",      "Why do NULL values appear in JOIN results? What do they mean?"),
        ("arrow.triangle.branch",  "3-way JOINs",        "How do 3-table JOINs work? Can you walk me through the logic step by step?")
    ]

    // MARK: - Send Message

    func send() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isLoading, !text.isEmpty else { return }
        inputText = ""

        let userMsg = ChatMessage(role: "user", content: text)
        messages.append(userMsg)

        isLoading = true
        Task {
            if apiKey.trimmingCharacters(in: .whitespaces).isEmpty {
                let question = text.lowercased()
                let topics = ["3-table", "3 table", "3-way", "three table", "three-table", "chain", "pipeline", "second join", "step 2", "enrollment", "course"]
                let reply: ChatMessage
                if let example = context.multi, topics.contains(where: question.contains),
                   !question.contains("wrong"), !question.contains("scenario") {
                    reply = ChatMessage(role: "assistant", content: "Join Students to Enrollments first, then match the result with Courses. " + example.insightText, trace: example.carolTrace)
                } else {
                    reply = ChatMessage(role: "assistant", content: simulateResponse(to: text))
                }
                try? await Task.sleep(nanoseconds: 800_000_000)
                messages.append(reply)
            } else {
                await callAnthropicAPI(userMessage: text)
            }
            isLoading = false
            if let review = pendingReview {
                pendingReview = nil
                explainFailedQuest(review)
            }
        }
    }

    func clearChat() {
        messages.removeAll()
        context.lastFailedQuest = nil
        pendingScenario = nil
    }

    func retry() {
        guard !isLoading, messages.last?.isError == true,
              let question = messages.dropLast().last, question.role == "user" else { return }
        messages.removeLast(2)
        sendSuggestion(question.content)
    }

    func sendSuggestion(_ prompt: String) {
        guard !isLoading else { return }
        let draft = inputText
        inputText = prompt
        send()
        inputText = draft
    }

    // MARK: - Context-Aware Quick Actions

    func explainFailedQuest(_ quest: Quest) {
        if isLoading {
            pendingReview = quest
            return
        }
        pendingScenario = nil
        context.lastFailedQuest = quest
        sendSuggestion("I got “" + quest.title + "” wrong. Can you explain the reasoning?")
    }

    func generateCustomScenario() {
        let prompt = "Generate a fresh, original real-world scenario where I need to decide between INNER JOIN, LEFT JOIN, or RIGHT JOIN. Don't reveal the answer — let me figure it out."
        sendSuggestion(prompt)
    }

    // MARK: - Anthropic API Call

    private func callAnthropicAPI(userMessage: String) async {
        guard let url = URL(string: "https://api.anthropic.com/v1/messages") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json",  forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey,              forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01",        forHTTPHeaderField: "anthropic-version")

        // Build conversation history (exclude error messages)
        let history = messages.dropLast().filter { !$0.isError }.map {
            ["role": $0.role, "content": $0.content]
        }

        let body: [String: Any] = [
            "model":      "claude-opus-4-6",
            "max_tokens": 512,
            "system":     systemPrompt,
            "messages":   history + [["role": "user", "content": userMessage]]
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                messages.append(ChatMessage(role: "assistant",
                    content: "Request failed (\(status)). Check the API key and service availability.", isError: true))
                return
            }

            if let json       = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let content    = json["content"] as? [[String: Any]],
               let firstBlock = content.first,
               let text       = firstBlock["text"] as? String {
                messages.append(ChatMessage(role: "assistant", content: text))
            } else {
                messages.append(ChatMessage(role: "assistant", content: "No readable answer. Please retry.", isError: true))
            }
        } catch {
            messages.append(ChatMessage(role: "assistant",
                content: "Network error: \(error.localizedDescription)", isError: true))
        }
    }

    // MARK: - Simulation Mode (no API key required)
    // Covers the most common SQL JOIN questions for SSC demo purposes.

    private func simulateResponse(to input: String) -> String {
        let q = input.lowercased()

        if let quest = context.lastFailedQuest, q.contains("wrong") || q.contains("mistake") || q.contains("fail") {
            return quest.explanation + "\n\n" + quest.hint
        }
        if q.contains("scenario") || q.contains("generate") {
            let scenarios: [(String, JoinType, String)] = [
                ("Orders is on the left and Products on the right. Keep all orders, even when the product was deleted.",
                 .left, "Orders is the left table, and every order must stay."),
                ("Join Tickets to Events in that order. Include every event, even one with no tickets sold.",
                 .right, "Events is on the right. A RIGHT JOIN preserves unsold events."),
                ("Join Authors to Books. Only include pairs where the author ID matches.",
                 .inner, "Only matched author and book pairs belong in this report.")
            ]
            let (problem, answer, reason) = scenarios[scenarioIndex]
            pendingScenario = (answer, reason)
            scenarioIndex = (scenarioIndex + 1) % scenarios.count
            return problem + " Which JOIN would you choose?"
        }
        let words = q.split { !$0.isLetter }.joined(separator: " ")
        if let scenario = pendingScenario, let choice = JoinType.allCases.first(where: {
            words == $0.rawValue.lowercased() || words + " join" == $0.rawValue.lowercased()
        }) {
            pendingScenario = nil
            let verdict = choice == scenario.answer ? "Correct." : "Use " + scenario.answer.rawValue + "."
            return verdict + " " + scenario.reason
        }
        if q.contains("inner join") || q.contains("inner") && q.contains("analogy") {
            return "Think of INNER JOIN like a guest list for a VIP event. Only people whose names appear on BOTH the venue's list AND the organizer's list get in. Anyone on just one list gets turned away. Only matched rows survive.\n```sql\nSELECT * FROM A\nINNER JOIN B ON A.id = B.id;\n```"
        }
        if q.contains("left") && q.contains("right") {
            return "LEFT JOIN says 'keep EVERYONE from the left table, bring in right-table data where it matches.' RIGHT JOIN says the opposite. The key insight: For unmatched rows, the missing side is filled with NULL. Left JOIN → NULLs in right columns. Right JOIN → NULLs in left columns."
        }
        if q.contains("null") {
            return "NULL can come from the original data or from a missing match. A LEFT JOIN on Students-Clubs with Carol having no club will show `Carol | NULL` — telling you exactly who isn't assigned yet."
        }
        if q.contains("left") { return "LEFT JOIN keeps Carol even without a club. Her club field becomes NULL." }
        if q.contains("right") { return "RIGHT JOIN keeps Chess Club even without a matching student. Its student fields become NULL." }
        if q.contains("difference") || q.contains("when to use") {
            return "Quick rule of thumb: INNER = 'I only want fully matched pairs.' LEFT = 'I need every row from my main table, optionally enriched by the second.' RIGHT = 'I need every row from my secondary table, optionally enriched by the first.' When in doubt, LEFT JOIN is the most commonly needed in real-world reporting."
        }

        if let join = context.activeJoin {
            return "Explore currently uses " + join.rawValue + ". " + join.sqlDescription + " Try asking about NULL or comparing LEFT and RIGHT."
        }
        return "Try asking about INNER JOIN, NULL, or how LEFT and RIGHT differ."
    }
}
