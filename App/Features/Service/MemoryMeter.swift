import LiteboxCore
import SwiftUI

struct MemoryMeter: View {
  let megabytes: Int

  private let limit = 1024

  var body: some View {
    HStack(spacing: Spacing.medium) {
      Image(systemName: "memorychip")
        .foregroundStyle(Color(.textSecondary))
        .frame(width: Measure.symbolColumn)
        .accessibilityHidden(true)
      Gauge(value: Double(min(megabytes, limit)), in: 0...Double(limit)) {
        Text("Memory")
          .font(.callout)
          .foregroundStyle(Color(.textSecondary))
      } currentValueLabel: {
        Text("\(megabytes.memoryText) of \(limit.memoryText)")
          .foregroundStyle(Color(.textSecondary))
      }
      .gaugeStyle(.accessoryLinearCapacity)
      .tint(Color(.selection))
    }
  }
}

#Preview {
  MemoryMeter(megabytes: 212)
    .padding()
    .frame(width: Measure.details)
}
