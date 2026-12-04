@MainActor
public final class ViewModelScope<Model> {
    private let make: () -> Model
    private lazy var instance = make()
    public init(_ make: @escaping () -> Model) { self.make = make }
    public func resolve() -> Model { instance }
}
