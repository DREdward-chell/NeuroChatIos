import UIKit
import WidgetLifecycle

@MainActor
public protocol WidgetItem: AnyObject {
    associatedtype Model
    func bind(_ scope: ViewModelScope<Model>)
}

@MainActor
public protocol WidgetItemFactory {
    associatedtype Item: UIViewController, WidgetItem
    func create() -> Item
}

public extension WidgetItemFactory {
    func create(in scope: ViewModelScope<Item.Model>) -> Item {
        let item = create()
        item.bind(scope)
        return item
    }
}
