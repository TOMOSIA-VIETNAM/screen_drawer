// Screen Draw
// Copyright (C) 2023 TOMOSIA
// Based on QuickDraw, Copyright (C) Max Chuquimia
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import AppKit
import AVFoundation
import Foundation
import ScreenCaptureKit

final class ScreenRecorder: NSObject {
    /// The app records one screen at a time; the canvas starts and stops it, the status bar shows its time
    static let shared = ScreenRecorder()

    private var input: AVCaptureScreenInput?
    private let output = AVCaptureMovieFileOutput()
    private let session = AVCaptureSession()
    var isRecording: Watchable<Bool> = .init(false)
    var screenshotDirectory: URL?
    /// The movie being written by the current recording
    private var videoUrl: URL?
    /// Stops whichever capture `record` started; the movie file is complete once `didFinishRecording(to:)` runs
    private var stopCapture: (() -> Void)?

    override init() {
        super.init()
    }

    /// `rect` is in points, top-left origin, relative to the display
    func record(rect: CGRect?, displayId: CGDirectDisplayID) {
        if #available(macOS 10.15, *) {
            if !CGPreflightScreenCaptureAccess() {
                print("The current process not already has screen capture access ")
                CGRequestScreenCaptureAccess()
                return
            }
        }

        screenshotDirectory = Screenshotter.shared.screenshotDirectory ?? askForDirectory()
        guard let directory = screenshotDirectory else {
            LogError("No folder to save the recording into")
            return
        }

        // Kept until the movie file is complete, see `didFinishRecording(to:)`
        _ = directory.startAccessingSecurityScopedResource()

        let videoUrl = directory
            .appendingPathComponent("\(Persistence.preferredFilenamePrefix) Recording \(Date().as(.screenshot))")
            .appendingPathExtension("mov")
        self.videoUrl = videoUrl

        // AVCaptureScreenInput is deprecated on macOS 15 and keeps asking for permission there
        if #available(macOS 15.0, *) {
            recordWithScreenCaptureKit(rect: rect, displayId: displayId, to: videoUrl)
        } else {
            recordWithAVCapture(rect: rect, displayId: displayId, to: videoUrl)
        }
    }

    func stop() {
        stopCapture?()
        stopCapture = nil
        isRecording.send(false)
    }

    /// Shows the folder picker on the main thread and waits for the answer, since `record` runs on a background queue
    private func askForDirectory() -> URL? {
        let pick = { Screenshotter.shared.showLocationPicker() }
        return Thread.isMainThread ? pick() : DispatchQueue.main.sync(execute: pick)
    }

    /// The capture ended: `url` is the finished movie, `nil` when nothing could be recorded
    private func didFinishRecording(to url: URL?) {
        DispatchQueue.main.async {
            self.screenshotDirectory?.stopAccessingSecurityScopedResource()
            if let url = url {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        }
    }

    private func didStartRecording(stop: @escaping () -> Void) {
        stopCapture = stop
        isRecording.send(true)
    }
}

// MARK: - ScreenCaptureKit (macOS 15+)

@available(macOS 15.0, *)
extension ScreenRecorder: SCRecordingOutputDelegate {
    private func recordWithScreenCaptureKit(rect: CGRect?, displayId: CGDirectDisplayID, to url: URL) {
        SystemScreenCapture.streamSetup(display: displayId, rect: rect, showsCursor: true) { setup in
            guard let (filter, configuration) = setup else { return self.didFinishRecording(to: nil) }
            configuration.showMouseClicks = true

            let recordingConfiguration = SCRecordingOutputConfiguration()
            recordingConfiguration.outputURL = url
            recordingConfiguration.outputFileType = .mov
            let recordingOutput = SCRecordingOutput(configuration: recordingConfiguration, delegate: self)

            let stream = SCStream(filter: filter, configuration: configuration, delegate: nil)
            do {
                try stream.addRecordingOutput(recordingOutput)
            } catch {
                LogError(error)
                return self.didFinishRecording(to: nil)
            }

            stream.startCapture { error in
                if let error = error {
                    LogError(error)
                    return self.didFinishRecording(to: nil)
                }
                Log("Start Recording")
                // The closure keeps the stream, and with it the recording output, alive until stopped
                self.didStartRecording { stream.stopCapture() }
            }
        }
    }

    func recordingOutputDidFinishRecording(_ recordingOutput: SCRecordingOutput) {
        Log("Stop Recording")
        didFinishRecording(to: videoUrl)
    }

    func recordingOutput(_ recordingOutput: SCRecordingOutput, didFailWithError error: Error) {
        LogError(error)
        didFinishRecording(to: nil)
    }
}

// MARK: - AVFoundation (before macOS 15)

extension ScreenRecorder: AVCaptureFileOutputRecordingDelegate {
    private func recordWithAVCapture(rect: CGRect?, displayId: CGDirectDisplayID, to url: URL) {
        guard let input = AVCaptureScreenInput(displayID: displayId) else {
            Log("ScreenRecorder cannot create AVCaptureScreenInput")
            didFinishRecording(to: nil)
            return
        }

        self.input = input
        input.scaleFactor = 1.0
        input.capturesCursor = true
        input.capturesMouseClicks = true

        if let rect = rect {
            // AVCaptureScreenInput crops with a bottom-left origin; flipping reads the screens and menu bar, which belong to the main thread
            let flip = { rect.flippedWitoutMenuScreenBounds }
            input.cropRect = Thread.isMainThread ? flip() : DispatchQueue.main.sync(execute: flip)
        }

        session.sessionPreset = .high
        if session.canAddInput(input) {
            session.addInput(input)
        }
        if session.canAddOutput(output) {
            session.addOutput(output)
        }

        session.commitConfiguration()
        session.startRunning()
        output.startRecording(to: url, recordingDelegate: self)
        didStartRecording { [weak self] in
            guard let self = self else { return }
            self.output.stopRecording()
            self.session.stopRunning()
            self.session.removeOutput(self.output)
            if let input = self.input {
                self.session.removeInput(input)
            }
        }
    }

    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        Log("Start Recording")
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        Log("Stop Recording")
        didFinishRecording(to: outputFileURL)
    }
}
