import XCTest
@testable import Screen_Draw

final class RecordingTimerTests: XCTestCase {
    private var isRecording: Watchable<Bool>!
    private var date: Date!
    private var sut: RecordingTimer!

    override func setUp() {
        super.setUp()
        isRecording = .init(false)
        date = Date(timeIntervalSince1970: 1_000)
        sut = RecordingTimer(isRecording: isRecording, now: { [unowned self] in self.date })
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    func test_init_notRecording_hasNoText() {
        XCTAssertNil(sut.elapsedText.value)
    }

    func test_recordingStarts_showsZero() {
        isRecording.value = true
        XCTAssertEqual(sut.elapsedText.value, "0:00")
    }

    func test_tick_showsTimeSinceStart() {
        isRecording.value = true
        date += 65
        sut.tick()
        XCTAssertEqual(sut.elapsedText.value, "1:05")
    }

    func test_defaultClock_startsAtZero() {
        let timer = RecordingTimer(isRecording: .init(true))
        XCTAssertEqual(timer.elapsedText.value, "0:00")
    }

    func test_recordingStops_clearsText() {
        isRecording.value = true
        isRecording.value = false
        XCTAssertNil(sut.elapsedText.value)
    }

    func test_tick_afterStop_keepsTextCleared() {
        isRecording.value = true
        isRecording.value = false
        date += 10
        sut.tick()
        XCTAssertNil(sut.elapsedText.value)
    }

    func test_restart_countsFromNewStart() {
        isRecording.value = true
        date += 30
        isRecording.value = false
        isRecording.value = true
        XCTAssertEqual(sut.elapsedText.value, "0:00")
    }

    func test_timer_updatesTextEverySecond() {
        isRecording.value = true
        date += 3
        let updated = expectation(description: "timer ticked")
        sut.elapsedText.value(self) { text in
            if text == "0:03" { updated.fulfill() }
        }
        wait(for: [updated], timeout: 3)
    }

    func test_format_underAnHour_isMinutesAndSeconds() {
        XCTAssertEqual(RecordingTimer.format(0), "0:00")
        XCTAssertEqual(RecordingTimer.format(9.9), "0:09")
        XCTAssertEqual(RecordingTimer.format(3599), "59:59")
    }

    func test_format_fromAnHour_includesHours() {
        XCTAssertEqual(RecordingTimer.format(3600), "1:00:00")
        XCTAssertEqual(RecordingTimer.format(3723), "1:02:03")
    }

    func test_format_negative_isZero() {
        XCTAssertEqual(RecordingTimer.format(-5), "0:00")
    }
}
