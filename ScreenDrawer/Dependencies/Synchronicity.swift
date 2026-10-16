//
//  Synchronicity.swift
//  AppReviews
//
//  Created by Max Chuquimia on 21/2/19.
//  Copyright © 2019 Chuquimian Productions. All rights reserved.
//

import Foundation

extension DispatchQueue {
    private static let backgroundKey = DispatchSpecificKey<Void>()

    static let background: DispatchQueue = {
        let queue = DispatchQueue(label: "the-background")
        queue.setSpecific(key: backgroundKey, value: ())
        return queue
    }()

    // `OperationQueue.current` is nil on a plain dispatch queue, so tag the queue instead
    static var isBackground: Bool {
        return DispatchQueue.getSpecific(key: backgroundKey) != nil
    }

    static var isMain: Bool {
        return OperationQueue.current?.underlyingQueue == DispatchQueue.main
    }
}

protocol AsyncFunctions: AnyObject { }

extension AsyncFunctions {

    func async(_ code: @escaping () -> ()) {

        if DispatchQueue.isBackground {
            code()
        } else {
            DispatchQueue.background.async(execute: code)
        }
    }

    func async(_ code: @escaping (Self) -> ()) {
        if DispatchQueue.isBackground {
            code(self)
        } else {
            DispatchQueue.background.async { [weak self] in
                guard let self = self else { return }
                code(self)
            }
        }
    }

    func main(_ code: @escaping () -> ()) {
        if DispatchQueue.isMain {
            code()
        } else {
            DispatchQueue.main.async(execute: code)
        }
    }

    func main(_ code: @escaping (Self) -> ()) {
        if DispatchQueue.isMain {
            code(self)
        } else {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                code(self)
            }
        }
    }

}
