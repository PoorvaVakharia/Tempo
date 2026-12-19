import AVFoundation
import Vision

final class Camera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let queue = DispatchQueue(label: "tempo.vision")
    private let session = AVCaptureSession()
    private var callback: ((Bool?) -> Void)?
    private var last = -10.0

    func start(_ receive: @escaping (Bool?) -> Void) {
        queue.async {
            guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
                receive(nil)
                return
            }
            if self.session.inputs.isEmpty {
                guard let device = AVCaptureDevice.default(for: .video),
                      let input = try? AVCaptureDeviceInput(device: device) else {
                    receive(nil)
                    return
                }
                let output = AVCaptureVideoDataOutput()
                output.alwaysDiscardsLateVideoFrames = true
                output.setSampleBufferDelegate(self, queue: self.queue)
                self.session.sessionPreset = .low
                guard self.session.canAddInput(input) else { receive(nil); return }
                self.session.addInput(input)
                guard self.session.canAddOutput(output) else {
                    self.session.removeInput(input)
                    receive(nil)
                    return
                }
                self.session.addOutput(output)
            }
            self.callback = receive
            self.session.startRunning()
            if !self.session.isRunning { receive(nil) }
        }
    }

    func stop() {
        queue.async {
            self.callback = nil
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - last >= 2, let callback,
              let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        last = now
        let request = VNDetectFaceRectanglesRequest()
        do {
            try VNImageRequestHandler(cvPixelBuffer: buffer, options: [:]).perform([request])
            callback(!(request.results ?? []).isEmpty)
        } catch { callback(nil) }
    }
}
