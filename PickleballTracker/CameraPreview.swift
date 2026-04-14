import SwiftUI
import AVFoundation
import UIKit

struct CameraPreview: UIViewRepresentable {
    
    let session: AVCaptureSession
    
    // Nested class so layer always stays correct size
    class PreviewUIView: UIView {
        var previewLayer: AVCaptureVideoPreviewLayer?
        
        override func layoutSubviews() {
            super.layoutSubviews()
            previewLayer?.frame = bounds  // auto-updates on resize/rotation
        }
    }
    
    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        
        view.previewLayer = previewLayer
        view.layer.addSublayer(previewLayer)
        
        return view
    }
    
    // Must match return type of makeUIView
    func updateUIView(_ uiView: PreviewUIView, context: Context) {}
}
