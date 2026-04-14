import SwiftUI
import Combine

@MainActor
class BallTrackerViewModel: ObservableObject {
    
    // MARK: - Camera
    let cameraManager = CameraManager()
    
    // MARK: - Ball Tracking
    @Published var ballPosition: CGPoint?
    @Published var trail: [CGPoint] = []
    @Published var detected = false
    
    // MARK: - Events
    @Published var showBounce = false
    @Published var callText: String?
    
    // MARK: - Replay
    @Published var showReplay = false
    
    // MARK: - Court Setup
    @Published var courtPoints: [CGPoint] = []
    @Published var isSettingCourt = true
    
    private let maxTrail = 30
    private let backendURL = URL(string: "http://172.20.10.2:8000/detect")!
    private var lastFrameTime: Date = .distantPast
    private let frameInterval: TimeInterval = 0.1 // 10 frames per second max
    // MARK: - Start Camera
    func start() {
        cameraManager.frameHandler = { [weak self] image in
            guard let self = self else { return }
            
            let now = Date()
            guard now.timeIntervalSince(self.lastFrameTime) >= self.frameInterval else { return }
            self.lastFrameTime = now
            
            Task { @MainActor in
                await self.sendFrame(image: image)
            }
        }
        cameraManager.start()
    }
    
    // MARK: - Send Frame to Backend
    // MARK: - Send Frame to Backend
    func sendFrame(image: UIImage) async {
        let image = resizeImage(image, to: CGSize(width: 640, height: 360))
        guard let data = image.jpegData(compressionQuality: 0.3) else { return }
        
        // DEBUG
        if let debugURL = URL(string: "http://172.20.10.2:8000/debug") {
            var debugReq = URLRequest(url: debugURL)
            debugReq.httpMethod = "POST"
            debugReq.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            _ = try? await URLSession.shared.upload(for: debugReq, from: data)
        }
        
        var request = URLRequest(url: backendURL)
        request.httpMethod = "POST"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        
        do {
            let (responseData, _) = try await URLSession.shared.upload(for: request, from: data)
            let result = try JSONDecoder().decode(Response.self, from: responseData)
            handleResponse(result)
        } catch {
            print("Network error: \(error.localizedDescription)")
        }
    }
    func resizeImage(_ image: UIImage, to size: CGSize) -> UIImage {
           UIGraphicsBeginImageContextWithOptions(size, false, 1.0)
           image.draw(in: CGRect(origin: .zero, size: size))
           let resized = UIGraphicsGetImageFromCurrentImageContext()!
           UIGraphicsEndImageContext()
           return resized
       }
    // MARK: - Handle Backend Response
    func handleResponse(_ res: Response) {
        detected = res.detected
        
        if res.detected, let x = res.x, let y = res.y {
            let point = CGPoint(x: x, y: y)
            ballPosition = point
            
            trail.append(point)
            if trail.count > maxTrail {
                trail.removeFirst()
            }
        }
        
        if res.bounce == true {
            showBounce = true
            Task {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                showBounce = false
            }
        }
        
        if let call = res.call {
            callText = call
            Task {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                callText = nil
            }
        }
    }
    
    // MARK: - Court Setup
    func addCourtPoint(_ point: CGPoint) {
        guard courtPoints.count < 4 else { return }
        courtPoints.append(point)
        
        if courtPoints.count == 4 {
            isSettingCourt = false
            Task {
                await sendCourtToBackend()
            }
        }
    }
    
    func resetCourt() {
        courtPoints.removeAll()
        isSettingCourt = true
    }
    
    func undoLastCourtPoint() {
        guard !courtPoints.isEmpty else { return }
        courtPoints.removeLast()
        if !isSettingCourt {
            isSettingCourt = true
        }
    }
    
    func sendCourtToBackend() async {
        guard let url = URL(string: "http://172.20.10.2:8000/set_court") else { return }
        
        let points = courtPoints.map { ["x": $0.x, "y": $0.y] }
        
        // Get actual screen size
        let screen = UIScreen.main.bounds.size
        let body: [String: Any] = [
            "points": points,
            "screen_size": ["width": screen.width, "height": screen.height]
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let _ = try await URLSession.shared.data(for: request)
            print("Court sent successfully")
        } catch {
            print("Court setup error: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Dispute
    func triggerDispute() {
        showReplay = true
        Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            showReplay = false
        }
    }
    
    // MARK: - Share Frame
    func shareFrame() {
        let renderer = ImageRenderer(content:
            OverlayView(viewModel: self)
        )
        
        if let image = renderer.uiImage {
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = scene.windows.first,
               let root = window.rootViewController {
                
                let vc = UIActivityViewController(activityItems: [image], applicationActivities: nil)
                root.present(vc, animated: true)
            }
        }
    }
}

// MARK: - API Response Model
struct Response: Codable, Sendable {
    let detected: Bool
    let x: CGFloat?
    let y: CGFloat?
    let confidence: Double?
    let bounce: Bool?
    let call: String?
}
