import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = BallTrackerViewModel()
    
    var body: some View {
        ZStack {
            // Camera Preview
            CameraPreview(session: viewModel.cameraManager.session)
                .ignoresSafeArea()
            
            // Overlay
            OverlayView(viewModel: viewModel)
            
            // Bottom Controls
            VStack {
                Spacer()
                
                // Undo button during court setup
                if viewModel.isSettingCourt && !viewModel.courtPoints.isEmpty {
                    Button("↩ Undo Last Point") {
                        viewModel.undoLastCourtPoint()
                    }
                    .padding()
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .padding(.bottom, 8)
                }
                
                if viewModel.showReplay {
                    Button("Share") {
                        viewModel.shareFrame()
                    }
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                } else if !viewModel.isSettingCourt {
                    Button("DISPUTE") {
                        viewModel.triggerDispute()
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.red)
                    .foregroundColor(.white)
                    .font(.title)
                }
            }
            .padding()
        }
        .onAppear {
            viewModel.start()
        }
    }
}
