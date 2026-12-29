import SwiftUI

struct RackPosts: View {
  var body: some View {
    HStack {
      post
      Spacer()
      post
    }
    .padding(.horizontal, ServerMeasure.postInset)
    .frame(width: ServerMeasure.size.width)
    .accessibilityHidden(true)
  }

  private var post: some View {
    Rectangle()
      .fill(Color(.serverFrontShade))
      .stroke(Color(.serverEdge))
      .frame(width: ServerMeasure.postWidth)
  }
}

#Preview {
  RackPosts()
    .frame(height: 300)
    .padding()
}
