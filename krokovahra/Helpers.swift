//
//  Helpers.swift
//  krokovahra
//
//  Created by Mikulaš Paraska on 06.08.2025.
//

import Foundation
import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = .purple
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.fontWeight(.bold).frame(maxWidth: .infinity).padding().background(configuration.isPressed ? color.opacity(0.8) : color).foregroundColor(.white).cornerRadius(15)
    }
}
