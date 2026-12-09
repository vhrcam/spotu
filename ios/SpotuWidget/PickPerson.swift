import AppIntents
import WidgetKit

struct PersonEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Person"
    static var defaultQuery = PersonQuery()

    var id: String
    var name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct PersonQuery: EntityQuery {
    func entities(for identifiers: [PersonEntity.ID]) async throws -> [PersonEntity] {
        everyone().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [PersonEntity] { everyone() }

    func defaultResult() async -> PersonEntity? { everyone().first }

    private func everyone() -> [PersonEntity] {
        (Store.snapshot?.feed.people ?? []).map { PersonEntity(id: $0.id, name: $0.name) }
    }
}

struct PickPerson: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Choose a person"
    static var description = IntentDescription("Pick whose music this widget shows.")

    @Parameter(title: "Person") var person: PersonEntity?
}
