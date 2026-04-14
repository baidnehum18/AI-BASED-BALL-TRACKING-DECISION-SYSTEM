import SwiftUI

struct OverlayView: View {
    @ObservedObject var viewModel: BallTrackerViewModel
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                
                // MARK: - Trail (yellow fading)
                ForEach(Array(viewModel.trail.enumerated()), id: \.offset) { index, point in
                    Circle()
                        .fill(Color.yellow.opacity(Double(index) / Double(viewModel.trail.count)))
                        .frame(width: 8, height: 8)
                        .position(x: point.x * geo.size.width,   // ← multiply by screen size
                                  y: point.y * geo.size.height)
                }

                // MARK: - Ball (green circle)
                if let pos = viewModel.ballPosition, viewModel.detected {
                    Circle()
                        .stroke(Color.green, lineWidth: 3)
                        .frame(width: 30, height: 30)
                        .position(x: pos.x * geo.size.width,      // ← multiply by screen size
                                  y: pos.y * geo.size.height)
                }
                
                // MARK: - Not detected
                if !viewModel.detected {
                    Text("Ball Not Detected")
                        .foregroundColor(.red)
                        .font(.title)
                }
                
                // MARK: - Bounce label
                if viewModel.showBounce {
                    Text("BOUNCE")
                        .font(.largeTitle)
                        .bold()
                        .foregroundColor(.white)
                }
                
                // MARK: - IN / OUT call
                if let call = viewModel.callText {
                    Text(call)
                        .font(.largeTitle)
                        .bold()
                        .foregroundColor(call == "IN" ? .green : .red)
                        .position(x: geo.size.width / 2, y: 80)
                }
                
                // MARK: - Court Points (blue dots)
                ForEach(viewModel.courtPoints, id: \.self) { point in
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 10, height: 10)
                        .position(point)
                }
                
                // MARK: - Court Boundary (blue lines)
                if viewModel.courtPoints.count == 4 {
                    Path { path in
                        path.move(to: viewModel.courtPoints[0])
                        path.addLines(viewModel.courtPoints)
                        path.closeSubpath()
                    }
                    .stroke(Color.blue, lineWidth: 2)
                }
                
                // MARK: - Instruction text
                if viewModel.isSettingCourt {
                    Text("Tap 4 corners of the court")
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(10)
                        .position(x: geo.size.width / 2, y: geo.size.height - 80)
                }
            }
            // MARK: - Tap Gesture (VERY IMPORTANT)
            .contentShape(Rectangle()) // makes full screen tappable
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        if viewModel.isSettingCourt {
                            viewModel.addCourtPoint(value.location)
                        }
                    }
            )
        }
    }
}
