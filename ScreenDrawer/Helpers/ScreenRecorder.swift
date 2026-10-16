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

        // Ask for the folder before touching the session, so cancelling leaves nothing to undo.
        // `record` runs off the main thread and the folder panel is modal: show it on main and wait.
        let directory = Thread.isMainThread
            ? Screenshotter.shared.saveDirectoryAskingIfNeeded()
            : DispatchQueue.main.sync { Screenshotter.shared.saveDirectoryAskingIfNeeded() }
        guard let directory = directory else {
            LogError("No save folder chosen, recording not started")
            return
        }
        screenshotDirectory = directory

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
