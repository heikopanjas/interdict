import AppKit

/// Chooses a model in two steps: a provider, then one of its suitable models. Providers without a stored key are disabled. A third
/// menu chooses how much the model reasons.
@MainActor
internal final class ModelPicker: NSObject {
    internal static let providerWidth: CGFloat = 120
    internal static let modelWidth: CGFloat = 232
    private static let spacing: CGFloat = 8
    /// The width of both model menus together, which the menus on their own line share.
    internal static let width = ModelPicker.providerWidth + ModelPicker.spacing + ModelPicker.modelWidth

    internal let providerPopUp = NSPopUpButton()
    internal let modelPopUp = NSPopUpButton()
    internal let effortPopUp = NSPopUpButton()

    private let catalog: ModelCatalog
    private let read: () -> ModelChoice
    private let write: (ModelChoice) -> Void

    internal init(catalog: ModelCatalog, read: @escaping () -> ModelChoice, write: @escaping (ModelChoice) -> Void) {
        self.catalog = catalog
        self.read = read
        self.write = write
        super.init()
        self.providerPopUp.target = self
        self.providerPopUp.action = #selector(self.providerChanged(_:))
        self.modelPopUp.target = self
        self.modelPopUp.action = #selector(self.modelChanged(_:))
        self.effortPopUp.target = self
        self.effortPopUp.action = #selector(self.effortChanged(_:))
        let widths = [(self.providerPopUp, Self.providerWidth), (self.modelPopUp, Self.modelWidth), (self.effortPopUp, Self.width)]
        for (popUp, width) in widths {
            popUp.autoenablesItems = false
            popUp.widthAnchor.constraint(equalToConstant: width).isActive = true
        }
    }

    /// The provider and model menus on one line.
    internal var controls: NSStackView {
        let stack = NSStackView(views: [self.providerPopUp, self.modelPopUp])
        stack.spacing = Self.spacing
        return stack
    }

    internal func refresh() -> Void {
        let choice = self.read()
        let providerMenu = NSMenu()
        for provider in ProviderID.allCases {
            let item = NSMenuItem(title: provider.displayName, action: nil, keyEquivalent: "")
            item.representedObject = provider.rawValue
            item.isEnabled = self.catalog.hasKey(provider)
            providerMenu.addItem(item)
        }
        self.providerPopUp.menu = providerMenu
        self.providerPopUp.select(providerMenu.items.first { ($0.representedObject as? String) == choice.provider.rawValue })

        let modelMenu = NSMenu()
        var models = self.catalog.models(of: choice.provider)
        // The chosen model stays visible until the lists have loaded and the catalog has replaced it.
        if choice.model.isEmpty == false && models.contains(where: { $0.id == choice.model }) == false {
            models.insert(ModelInfo(id: choice.model, name: choice.model), at: 0)
        }
        if models.isEmpty == true {
            let placeholder = NSMenuItem(title: self.placeholder(for: choice.provider), action: nil, keyEquivalent: "")
            placeholder.isEnabled = false
            modelMenu.addItem(placeholder)
        }
        for model in models {
            let item = NSMenuItem(title: model.name, action: nil, keyEquivalent: "")
            item.representedObject = model.id
            modelMenu.addItem(item)
        }
        self.modelPopUp.menu = modelMenu
        if let selected = modelMenu.items.first(where: { ($0.representedObject as? String) == choice.model }) {
            self.modelPopUp.select(selected)
        }
        else {
            self.modelPopUp.selectItem(at: 0)
        }
        self.refreshEffort(of: choice)
    }

    /// Lists the efforts of the chosen model below the recommended one. A model without a choice of efforts disables the menu.
    private func refreshEffort(of choice: ModelChoice) -> Void {
        let model = self.catalog.model(of: choice)
        let support = model?.effort ?? .unknown
        var levels = support.levels
        // Like the chosen model, the chosen effort stays visible until the lists have loaded.
        if let effort = choice.effort, levels.contains(effort) == false {
            levels.insert(effort, at: 0)
        }
        var title = String(localized: "Recommended")
        if let recommended = support.recommended {
            title = String(localized: "Recommended (\(recommended.displayName))")
        }
        else if model != nil {
            title = String(localized: "Model Default")
        }
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: title, action: nil, keyEquivalent: ""))
        for level in levels {
            let item = NSMenuItem(title: level.displayName, action: nil, keyEquivalent: "")
            item.representedObject = level.rawValue
            menu.addItem(item)
        }
        self.effortPopUp.menu = menu
        self.effortPopUp.select(menu.items.first { ($0.representedObject as? String) == choice.effort?.rawValue })
        self.effortPopUp.isEnabled = levels.isEmpty == false
    }

    /// Saves the catalog's adjustment of the stored choice, such as the provider of the only stored key.
    internal func adopt() -> Void {
        let choice = self.read()
        let adjusted = self.catalog.adjusted(choice)
        if adjusted != choice {
            self.write(adjusted)
        }
    }

    /// A new provider starts with its preferred model.
    @objc internal func providerChanged(_ sender: NSPopUpButton) -> Void {
        if let rawValue = sender.selectedItem?.representedObject as? String, let provider = ProviderID(rawValue: rawValue) {
            if provider != self.read().provider {
                self.write(ModelChoice(provider: provider, model: self.catalog.preferredModel(of: provider)))
            }
        }
        self.refresh()
    }

    @objc internal func modelChanged(_ sender: NSPopUpButton) -> Void {
        if let model = sender.selectedItem?.representedObject as? String {
            let choice = self.read()
            // Efforts of different models are not comparable, so another model starts with its recommended one.
            if model != choice.model {
                self.write(ModelChoice(provider: choice.provider, model: model))
            }
        }
        self.refresh()
    }

    @objc internal func effortChanged(_ sender: NSPopUpButton) -> Void {
        if let item = sender.selectedItem {
            let choice = self.read()
            let effort = (item.representedObject as? String).flatMap { ReasoningEffort(rawValue: $0) }
            if effort != choice.effort {
                self.write(ModelChoice(provider: choice.provider, model: choice.model, effort: effort))
            }
        }
        self.refresh()
    }

    private func placeholder(for provider: ProviderID) -> String {
        if self.catalog.isLoaded == false {
            return String(localized: "Loading models…")
        }
        if self.catalog.hasKey(provider) == false {
            return String(localized: "Save an API key first")
        }
        return String(localized: "No suitable models")
    }
}
