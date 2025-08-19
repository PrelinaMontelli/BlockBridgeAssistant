//
//  Item.swift
//  BlockBridgeAssistant
//
//  Created by Prelina  on 2025/8/20.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
