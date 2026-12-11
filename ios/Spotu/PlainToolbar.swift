import SwiftUI

extension ToolbarContent {
    @ToolbarContentBuilder
    func plainBackground() -> some ToolbarContent {
        if #available(iOS 26.0, *) {
            sharedBackgroundVisibility(.hidden)
        } else {
            self
        }
    }
}
