import Cocoa

// A modal panel cannot run in a unit test (excluded from coverage): keep this wrapper as thin as possible.
// The panel itself is built and tested in `SystemFolderPicker.makePanel(title:)`.
extension SystemFolderPicker {
    func run(title: String) -> (confirmed: Bool, url: URL?) {
        let openPanel = SystemFolderPicker.makePanel(title: title)
        let result = openPanel.runModal()
        return (result == .OK, openPanel.url)
    }
}
