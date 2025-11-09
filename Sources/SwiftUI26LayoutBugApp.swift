//
//  SwiftUI26LayoutBugApp.swift
//  SwiftUI26LayoutBug
//
//  Created by John Bafford on 11/7/25.
//

import SwiftUI


/*
This minimal test case demonstrates a bug in iOS 26.0, 26.1, and 26.2 beta 1.

Reported as FB20969772

TO REPRODUCE:
* Run the app in iOS 26.
* Tap the Message text field to show the keyboard.
* Drag down on the screen as if to dismiss the keyboard, but stop before the keyboard is fully gone, then release.
* The keyboard stays on the screen, the UI stops responding, the CPU jumps to 100%, and memory use gradually increases.

Note that inconsistently, the issue will also present immediately, or by tapping on the text field to show the keyboard, without
the additional steps to partially drag the keyboard down.


DISCUSSION:
It appears that when SwiftUI views change size during a UIKit animation*, UIKit
gets stuck into an infinite loop calling layoutSubviews, which causes
the main thread to be fully consumed, and memory allocated every iteration
until the app is terminated for excess memory consumption.

In this particular example, the height change comes from the interaction of the .glassEffect
on the TextField in DemoView, and the .glassEffect in ScrollToBottomButton.

The issue disappears if:
	- either of the .glassEffect() calls on the TextField or in ScrollToBottomButton are removed
	- .ignoresSafeArea() in DemoView is removed
	- the `inputView` wrapper around `accessoryView` in the ContainerViewController is removed and accessoryView is added directly.

(Obviously, the full app requires all of those things, so removing them is not an acceptable workaround.)


* NOTE: I'm basing this assumption on an issue with identical symptoms I encountered in
May (on iOS 18), which I cannot reproduce now, that occurred when unrotating the contents
of a MKMapView embedded in a SwiftUI hierarchy, causing its compass control to disappear,
at the same time as the view was being resized (such as from a device rotation). It would seem
to be related because the liquid glass effect causes the view to change shape, at least visually.
*/


@main
struct SwiftUI26LayoutBugApp: App {
	var body: some Scene {
		WindowGroup {
			DemoView()
		}
	}
}


//MARK: -

struct DemoView: View {
    @State private var inputText = ""

    var body: some View {
        ContainerView {
			TextField("", text: $inputText, prompt: Text("Message"))
				.glassEffect(in: .rect(cornerRadius: 20))
        }
        .ignoresSafeArea(edges: [.top, .bottom])
    }
}


//MARK: -

struct ScrollToBottomButton: View {
	public var body: some View {
		Image(systemName: "arrow.down")
			.glassEffect(in: .circle)
	}
}


//MARK: -

final class ContainerViewController<AccessoryContent: View>: UIViewController {
	let accessoryHostingController: UIViewController

	init(accessoryContent: AccessoryContent) {
		self.accessoryHostingController = UIHostingController(rootView: accessoryContent)
		super.init(nibName: nil, bundle: nil)
	}

	required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

	public override func viewDidLoad() {
		super.viewDidLoad()

		// ACCESSORY VIEW
		let inputView = UIView()
		inputView.translatesAutoresizingMaskIntoConstraints = false

		view.addSubview(inputView)
		NSLayoutConstraint.activate([
			inputView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			inputView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			inputView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
		])

		// COLLECTION VIEW
		let layout = UICollectionViewCompositionalLayout { _, _ in
			return nil
		}
		
		let cv = UICollectionView(frame: .zero, collectionViewLayout: layout)
		cv.translatesAutoresizingMaskIntoConstraints = false
		cv.keyboardDismissMode = .interactive

		view.insertSubview(cv, belowSubview: inputView)

		NSLayoutConstraint.activate([
			cv.topAnchor.constraint(equalTo: view.topAnchor),
			cv.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			cv.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			cv.bottomAnchor.constraint(equalTo: view.bottomAnchor)
		])


		// Accessory SwiftUI host with padding (matches cell horizontal padding)
		addChild(accessoryHostingController)
		let accessoryView = accessoryHostingController.view!
		accessoryView.translatesAutoresizingMaskIntoConstraints = false
		inputView.addSubview(accessoryView)
		accessoryHostingController.didMove(toParent: self)
		NSLayoutConstraint.activate([
			accessoryView.topAnchor.constraint(equalTo: inputView.topAnchor, constant: 8),
			accessoryView.leadingAnchor.constraint(equalTo: inputView.leadingAnchor, constant: 16),
			accessoryView.trailingAnchor.constraint(equalTo: inputView.trailingAnchor, constant: -16),
			accessoryView.bottomAnchor.constraint(equalTo: inputView.bottomAnchor, constant: -8)
		])


		let hostingController = UIHostingController(rootView: ScrollToBottomButton())
		hostingController.view.translatesAutoresizingMaskIntoConstraints = false

		addChild(hostingController)
		view.addSubview(hostingController.view)
		hostingController.didMove(toParent: self)
		
		hostingController.view.isHidden = false

		NSLayoutConstraint.activate([
			hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
			hostingController.view.bottomAnchor.constraint(equalTo: inputView.topAnchor, constant: -8)
		])
	}
}


struct ContainerView<AccessoryContent : View >: UIViewControllerRepresentable {
	@ViewBuilder let accessoryContent: AccessoryContent

	func makeUIViewController(context: Context) -> ContainerViewController<AccessoryContent> {
		ContainerViewController(accessoryContent: accessoryContent)
	}

	func updateUIViewController(_ vc: UIViewControllerType, context: Context) {
	}
}
