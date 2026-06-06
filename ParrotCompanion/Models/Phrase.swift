import Foundation

struct Phrase: Codable, Identifiable, Hashable {
    let id: UUID
    let spanish: String
    let english: String
    let videoClipID: String?
    var lastSeen: Date?
    var box: Int
    var dueAt: Date

    init(
        id: UUID = UUID(),
        spanish: String,
        english: String,
        videoClipID: String? = nil,
        lastSeen: Date? = nil,
        box: Int = 0,
        dueAt: Date = .now
    ) {
        self.id = id
        self.spanish = spanish
        self.english = english
        self.videoClipID = videoClipID
        self.lastSeen = lastSeen
        self.box = box
        self.dueAt = dueAt
    }
}

extension Phrase {
    static let demo: [Phrase] = [
        .init(spanish: "¿Qué tal?", english: "How's it going?"),
        .init(spanish: "No tengo ni idea", english: "I have no idea"),
        .init(spanish: "Vamos a ver", english: "Let's see"),
        .init(spanish: "Me da igual", english: "I don't mind / it's all the same to me"),
        .init(spanish: "Está chido", english: "It's cool (MX)"),
        .init(spanish: "¿En serio?", english: "Seriously?"),
        .init(spanish: "Por si acaso", english: "Just in case"),
        .init(spanish: "Échale ganas", english: "Give it your all"),
        .init(spanish: "De repente", english: "Suddenly / all of a sudden"),
        .init(spanish: "Estoy harto", english: "I'm fed up"),
        .init(spanish: "Qué padre", english: "How cool (MX)"),
        .init(spanish: "Ya casi", english: "Almost there")
    ]
}
