import Cocoa

final class AppFilterBar: NSScrollView {
    static let height: CGFloat = 36
    private static let buttonHeight: CGFloat = 28
    private static let buttonSpacing: CGFloat = 6
    private static let allAppsTitle = NSLocalizedString("All apps", comment: "")
    private static let allAppsImage = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: nil)
    private let strip = NSView()
    private var choices = [AppFilterChoice]()
    private var buttons = [AppFilterChip]()
    private var selectedPid: pid_t?

    init() {
        super.init(frame: .zero)
        drawsBackground = false
        hasHorizontalScroller = true
        autohidesScrollers = true
        scrollerStyle = .overlay
        horizontalScrollElasticity = .none
        verticalScrollElasticity = .none
        documentView = strip
        setAccessibilityLabel(NSLocalizedString("Filter by app", comment: "Application filters below the switcher search field"))
    }

    required init?(coder: NSCoder) {
        fatalError("Class only supports programmatic initialization")
    }

    var preferredWidth: CGFloat { strip.frame.width }

    func update(choices: [AppFilterChoice], icons: [pid_t: CGImage], selectedPid: pid_t?) {
        var needsLayout = buttons.isEmpty || choices != self.choices
        if needsLayout { rebuildButtons(choices) }
        for button in buttons {
            if let pid = button.pid, button.updateIcon(icons[pid]) { needsLayout = true }
            let state: NSControl.StateValue = button.pid == selectedPid ? .on : .off
            if button.state != state { button.state = state }
        }
        if needsLayout { layoutButtons() }
        self.selectedPid = selectedPid
    }

    func resetScroll() {
        scrollHorizontally(to: 0)
    }

    func revealSelection() {
        guard let button = buttons.first(where: { $0.pid == selectedPid }) else { return }
        strip.scrollToVisible(button.frame)
    }

    override func scrollWheel(with event: NSEvent) {
        guard event.scrollingDeltaX == 0, event.scrollingDeltaY != 0 else {
            super.scrollWheel(with: event)
            return
        }
        let scale: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 12
        scrollHorizontally(to: contentView.bounds.minX - event.scrollingDeltaY * scale)
    }

    private func scrollHorizontally(to offset: CGFloat) {
        let maxOffset = max(0, strip.frame.width - contentView.bounds.width)
        let clampedOffset = min(max(0, offset), maxOffset)
        guard contentView.bounds.minX != clampedOffset else { return }
        contentView.scroll(to: CGPoint(x: clampedOffset, y: 0))
        reflectScrolledClipView(contentView)
    }

    private func rebuildButtons(_ choices: [AppFilterChoice]) {
        let reusable = Dictionary(uniqueKeysWithValues: buttons.map { ($0.pid, $0) })
        self.choices = choices
        buttons = AppFilter.options(choices).map { option in
            let title = option?.title ?? Self.allAppsTitle
            let button = reusable[option?.pid] ?? AppFilterChip(pid: option?.pid, target: self, action: #selector(pick))
            button.title = title
            button.toolTip = title
            if option == nil { button.image = Self.allAppsImage }
            return button
        }
        strip.subviews = buttons
    }

    private func layoutButtons() {
        var offset: CGFloat = 0
        for button in buttons {
            let width = min(160, max(56, ceil(button.fittingSize.width)))
            button.frame = CGRect(x: offset, y: Self.height - Self.buttonHeight, width: width, height: Self.buttonHeight)
            offset += width + Self.buttonSpacing
        }
        strip.frame.size = CGSize(width: max(0, offset - Self.buttonSpacing), height: Self.height)
        scrollHorizontally(to: contentView.bounds.minX)
    }

    @objc private func pick(_ sender: AppFilterChip) {
        sender.state = sender.pid == selectedPid ? .on : .off
        guard SwitcherSession.isActive, selectedPid != sender.pid else { return }
        Windows.updateAppFilter(sender.pid)
        App.refreshUi(true)
        revealSelection()
    }
}

private final class AppFilterChip: NSButton {
    let pid: pid_t?
    private var iconSource: CGImage?

    init(pid: pid_t?, target: AnyObject, action: Selector) {
        self.pid = pid
        super.init(frame: .zero)
        self.target = target
        self.action = action
        bezelStyle = .rounded
        controlSize = .small
        font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        setButtonType(.pushOnPushOff)
        imagePosition = .imageLeading
        cell?.lineBreakMode = .byTruncatingTail
        refusesFirstResponder = true
    }

    required init?(coder: NSCoder) {
        fatalError("Class only supports programmatic initialization")
    }

    func updateIcon(_ source: CGImage?) -> Bool {
        guard iconSource !== source else { return false }
        iconSource = source
        image = source.map { NSImage(cgImage: $0, size: NSSize(width: 16, height: 16)) }
        return true
    }
}

extension TilesView {
    static func updateAppFilterBar() {
        var seen = Set<pid_t>()
        var apps = [(pid: pid_t, name: String)]()
        var icons = [pid_t: CGImage]()
        for window in Windows.list where window.shouldShowTheUser {
            let pid = window.application.pid
            guard seen.insert(pid).inserted else { continue }
            apps.append((pid, window.application.localizedName ?? ""))
            if let icon = window.application.icon { icons[pid] = icon }
        }
        let choices = AppFilter.choices(apps, unnamed: NSLocalizedString("App", comment: "Application with no localized name"))
        let selected = AppFilter.resolvedSelection(SwitcherSession.current?.appFilterPid, choices: choices)
        appFilterBar.update(choices: choices, icons: icons, selectedPid: selected)
    }
}

final class SwitcherSearchField: NSSearchField {
    override func mouseDown(with event: NSEvent) {
        if !TilesView.isSearchEditing { TilesView.enableSearchEditing() }
        super.mouseDown(with: event)
    }
}
