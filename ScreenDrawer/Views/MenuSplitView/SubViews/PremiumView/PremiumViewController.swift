import Cocoa

class PremiumViewController: NSViewController {
    @IBOutlet var purchaseButton: NSButton!
    override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }

    private func setup() {
        purchaseButton.title = "120.000 VND"
    }

    @IBAction func onTapResotre(_ sender: Any) {
    }

    @IBAction func onTapPurchase(_ sender: Any) {
    }
}
