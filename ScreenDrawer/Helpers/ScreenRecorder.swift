//
//  ScreenRecorder.swift
//  ScreenDrawer
//
//  Created by kii on 19/02/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import AppKit
import AVFoundation
import Foundation

final class ScreenRecorder: NSObject {
    private var input: AVCaptureScreenInput?
    private let output = AVCaptureMovieFileOutput()
    private let session = AVCaptureSession()
    var isRecording: Watchable<Bool> = .init(false)
    var screenshotDirectory: URL?
    override init() {
        super.init()
    }

    func record(rect: CGRect?, displayId: CGDirectDisplayID) {
        if #available(macOS 10.15, *) {
            if !CGPreflightScreenCaptureAccess() {
                print("The current process not already has screen capture access ")
                CGRequestScreenCaptureAccess()
                return
            }
        }

        guard let input = AVCaptureScreenInput(displayID: displayId) else {
            Log("ScreenRecorder cannot create AVCaptureScreenInput")
            return
        }

        self.input = input
        input.scaleFactor = 1.0
        input.capturesCursor = true
        input.capturesMouseClicks = true
        
        if let rect = rect {
            input.cropRect = rect
        }
        
        session.sessionPreset = .high
        if session.canAddInput(input) {
            session.addInput(input)
        }
        if session.canAddOutput(output) {
            session.addOutput(output)
        }

        screenshotDirectory = Screenshotter.shared.screenshotDirectory

        if screenshotDirectory == nil {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.screenshotDirectory = Screenshotter.shared.showLocationPicker()
            }
        }
        guard let directory = screenshotDirectory else {
            LogError("Not Find path")
            return
        }
        _ = directory.startAccessingSecurityScopedResource()

        let videoUrl = directory
            .appendingPathComponent("\(Persistence.preferredFilenamePrefix) Recording \(Date().as(.screenshot))")
            .appendingPathExtension("mov")

        session.commitConfiguration()
        session.startRunning()
        output.startRecording(to: videoUrl, recordingDelegate: self)
        isRecording.send(true)
    }

    func stop() {
        output.stopRecording()
        session.stopRunning()
        session.removeOutput(output)
        if let input = input {
            session.removeInput(input)
        }
        screenshotDirectory?.stopAccessingSecurityScopedResource()
        isRecording.send(false)
    }
}

extension ScreenRecorder: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        Log("Start Recording")
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        Log("Stop Recording")
        NSWorkspace.shared.activateFileViewerSelecting([outputFileURL])
    }
}
