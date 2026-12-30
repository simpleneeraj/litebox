import SwiftUI

extension ServerPainter {
  func paintFrontPanel() {
    fill(Isometric.front(-84...84, below: 7...33), .serverSlot, line: .serverEdge)
    for x in [-78.0, -68, -58] {
      fill(Isometric.front(x...x + 6, below: 12...17), lamp)
    }
    fill(Isometric.front(-78...(-52), below: 23...28), .partSide, line: .serverEdge)
    switch kind {
    case .website, nil: paintVents()
    case .api: paintNetworkPorts()
    case .cache: paintSlimDrives()
    case .database: paintDriveBays()
    }
  }

  func paintSidePanel() {
    for y in stride(from: -29.0, through: 71, by: 9) {
      fill(Isometric.side(y...y + 5, below: 10...30), .serverSlot)
    }
    fill(Isometric.side(-60...(-44), below: 11...20), .serverSlot, line: .serverEdge)
    fill(Isometric.side(-82...(-66), below: 11...20), .serverSlot, line: .serverEdge)
    fill(Isometric.side(-82...(-44), below: 25...29), .serverShine)
  }

  private func paintVents() {
    for x in stride(from: -40.0, to: 78, by: 7) {
      fill(Isometric.front(x...x + 3, below: 11...29), .serverShine)
    }
  }

  private func paintNetworkPorts() {
    for x in stride(from: -40.0, to: 74, by: 20) {
      fill(Isometric.front(x...x + 15, below: 11...18), .partFront, line: partLine)
      fill(Isometric.front(x...x + 15, below: 22...29), .partFront, line: partLine)
      fill(Isometric.front(x + 11...x + 13, below: 12...14), lamp)
    }
  }

  private func paintSlimDrives() {
    for x in stride(from: -40.0, to: 76, by: 12) {
      fill(Isometric.front(x...x + 9, below: 10...30), .partFront, line: partLine)
      fill(Isometric.front(x + 3...x + 6, below: 13...16), lamp)
    }
  }

  private func paintDriveBays() {
    for x in stride(from: -42.0, to: 70, by: 31) {
      fill(Isometric.front(x...x + 28, below: 10...30), .partFront, line: partLine)
      fill(Isometric.front(x + 4...x + 19, below: 18...21), .serverSlot)
      fill(Isometric.front(x + 22...x + 25, below: 13...16), lamp)
    }
  }
}
