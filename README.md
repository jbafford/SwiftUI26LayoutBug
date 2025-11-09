# Mixed SwiftUI/UIKit environment causes liquid glass effects to freeze UI and consume all memory

FB20969772


## Description
Ordinary user interactions result in the UI freezing, 100% CPU use, and runaway memory consumption. This should, of course, not happen.


### TO REPRODUCE:
This Xcode project is a minimal-test case that reliably demonstrates the problem.

* Run the project in iOS 26.0, iOS 26.1 or 26.2 beta 1.
* Tap the Message text field to show the keyboard.
* Drag down on the screen as if to dismiss the keyboard, but stop before the keyboard is fully gone, then release.
* Observe that the keyboard stays on the screen, the UI stops responding, the CPU jumps to 100%, and memory use gradually increases.

I have confirmed this to happen on-device on iOS 26.1, and in simulator with 26.1 or 26.2 beta 1. This happens with Xcode 26.1 and 26.2 beta 1.

Note that inconsistently, the issue will also present immediately, or by tapping on the text field to show the keyboard, without
the additional steps to partially drag the keyboard down.


### DISCUSSION:
It appears that when SwiftUI views change size during a UIKit animation**, UIKit gets stuck into an infinite loop calling layoutSubviews, which causes
the main thread to be fully consumed, and memory allocated every iteration until the app is terminated for excess memory consumption.

In this particular example, the height change comes from the interaction of the .glassEffect on the TextField in DemoView, and the .glassEffect in ScrollToBottomButton.

The issue disappears if:
	- either of the `.glassEffect()` calls on the `TextField` or in `ScrollToBottomButton` are removed
	- `.ignoresSafeArea()` in `DemoView` is removed
	- the `inputView` wrapper around `accessoryView` in the `ContainerViewController` is removed and `accessoryView` is added directly.

(Obviously, the full app requires all of those things, so removing them is not an acceptable workaround.)


** NOTE: I'm basing this assumption on an issue with identical symptoms I encountered in May (on iOS 18), which I cannot reproduce now, that occurred when unrotating the contents of a MKMapView embedded in a SwiftUI hierarchy, causing its compass control to disappear, at the same time as the view was being resized (such as from a device rotation). It would seem to be related because the liquid glass effect causes the view to change shape, at least visually.
