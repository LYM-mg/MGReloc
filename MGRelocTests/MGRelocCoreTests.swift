import CoreLocation
import Foundation
import XCTest
@testable import MGReloc

final class CoordinateTransformTests: XCTestCase {
    func testMainlandCoordinateRoundTripsBetweenWGS84AndGCJ02() {
        let source = CLLocationCoordinate2D(latitude: 31.2304, longitude: 121.4737)
        let shifted = CoordinateTransform.wgs84ToGCJ02(lat: source.latitude, lon: source.longitude)
        let restored = CoordinateTransform.gcj02ToWGS84(lat: shifted.latitude, lon: shifted.longitude)

        XCTAssertTrue(CoordinateTransform.isInMainlandChina(lat: source.latitude, lon: source.longitude))
        XCTAssertNotEqual(shifted.latitude, source.latitude, accuracy: 1e-6)
        XCTAssertNotEqual(shifted.longitude, source.longitude, accuracy: 1e-6)
        XCTAssertEqual(restored.latitude, source.latitude, accuracy: 1e-6)
        XCTAssertEqual(restored.longitude, source.longitude, accuracy: 1e-6)
    }

    func testExcludedAndOverseasCoordinatesRemainUnchanged() {
        let locations = [
            CLLocationCoordinate2D(latitude: 22.3193, longitude: 114.1694), // Hong Kong
            CLLocationCoordinate2D(latitude: 35.6762, longitude: 139.6503)  // Tokyo
        ]

        for source in locations {
            let transformed = CoordinateTransform.wgs84ToGCJ02(lat: source.latitude, lon: source.longitude)
            XCTAssertEqual(transformed.latitude, source.latitude, accuracy: 1e-10)
            XCTAssertEqual(transformed.longitude, source.longitude, accuracy: 1e-10)
        }
    }
}

final class NMEAGeneratorTests: XCTestCase {
    func testCoordinateFormattingUsesCorrectMinutesAndHemisphere() throws {
        let latitude = try NMEAGenerator.formatCoordinate(-31.2304, isLatitude: true)
        let longitude = try NMEAGenerator.formatCoordinate(-121.4737, isLatitude: false)

        XCTAssertEqual(latitude.0, "3113.8240")
        XCTAssertEqual(latitude.1, "S")
        XCTAssertEqual(longitude.0, "12128.4220")
        XCTAssertEqual(longitude.1, "W")
    }

    func testCoordinateFormattingRejectsOutOfRangeAndNonFiniteValues() {
        XCTAssertThrowsError(try NMEAGenerator.formatCoordinate(91, isLatitude: true))
        XCTAssertThrowsError(try NMEAGenerator.formatCoordinate(.infinity, isLatitude: false))
    }

    func testSentenceChecksumAndLineEnding() {
        let body = "GPGLL,4916.45,N,12311.12,W,225444,A"
        XCTAssertEqual(NMEAGenerator.sentence(body: body), "$\(body)*31\r\n")
    }

    func testLocationSentencesAreDeterministicForFixedDate() throws {
        let date = Date(timeIntervalSince1970: 0)
        let target = TargetLocation(
            latitude: 31.2304,
            longitude: 121.4737,
            altitude: 12.5,
            speedKnots: 2.2,
            courseDegrees: 90
        )
        let sentences = try NMEAGenerator.locationSentences(for: target, at: date)

        XCTAssertEqual(Set(sentences.keys), Set([1, 2]))
        XCTAssertTrue(sentences[1]?.hasPrefix("$GPGGA,000000.00,") == true)
        XCTAssertTrue(sentences[2]?.hasPrefix("$GPRMC,000000.00,A,") == true)
        XCTAssertTrue(sentences.values.allSatisfy { $0.hasSuffix("\r\n") })
    }
}

final class GPXCodecTests: XCTestCase {
    func testExportAndParseRoundTripPreservesRouteAndWaypoints() throws {
        let points = [
            RoutePoint(latitude: 31.2304, longitude: 121.4737, altitude: 12.5),
            RoutePoint(latitude: 31.2310, longitude: 121.4750, altitude: 13.0)
        ]
        let waypoints = [
            RouteWaypoint(name: "Start & Café", latitude: 31.2304, longitude: 121.4737, altitude: 12.5)
        ]
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let data = GPXCodec.exportRoute(name: "Regression Route", points: points, waypoints: waypoints, startDate: date)
        let result = try GPXCodec.parse(data: data, defaultAltitude: 5)

        XCTAssertEqual(result.name, "Regression Route")
        XCTAssertEqual(result.points.count, points.count)
        XCTAssertEqual(result.waypoints.count, waypoints.count)
        XCTAssertEqual(result.points[0].latitude, points[0].latitude, accuracy: 1e-6)
        XCTAssertEqual(result.points[1].longitude, points[1].longitude, accuracy: 1e-6)
        XCTAssertEqual(result.waypoints[0].name, waypoints[0].name)
        XCTAssertTrue(result.hasElevation)
    }

    func testParserRejectsDocumentsWithoutCoordinates() {
        let xml = Data("<gpx version=\"1.1\"><metadata><name>Empty</name></metadata></gpx>".utf8)
        XCTAssertThrowsError(try GPXCodec.parse(data: xml)) { error in
            guard let gpxError = error as? GPXCodecError,
                  case .noCoordinates = gpxError else {
                return XCTFail("Expected noCoordinates, received \(error)")
            }
        }
    }
}

final class TrajectoryDriverTests: XCTestCase {
    func testRouteHoldsAtStartUntilLockThenAdvancesDeterministically() throws {
        let points = [
            RoutePoint(latitude: 31.2304, longitude: 121.4737),
            RoutePoint(latitude: 31.2304, longitude: 121.4837)
        ]
        let driver = try XCTUnwrap(TrajectoryDriver(
            points: points,
            preset: .walking,
            speedMetersPerSecond: 4,
            loopMode: .once,
            realisticMotionEnabled: false,
            waitForStartLock: true,
            briefStopsEnabled: false
        ))
        let initial = driver.currentTargetLocation()
        let waitingStep = driver.advance(toMonotonicTime: 100, stationaryJitter: false)

        XCTAssertTrue(waitingStep.progress.isWaitingForStartLock)
        XCTAssertEqual(waitingStep.location.longitude, initial.longitude, accuracy: 1e-10)
        XCTAssertTrue(driver.releaseStartLock(atMonotonicTime: 100))

        _ = driver.advance(toMonotonicTime: 100, stationaryJitter: false)
        let movingStep = driver.advance(toMonotonicTime: 101, stationaryJitter: false)

        XCTAssertFalse(movingStep.progress.isWaitingForStartLock)
        XCTAssertGreaterThan(movingStep.progress.cumulativeTraveledMeters, 0)
        XCTAssertGreaterThan(movingStep.location.longitude, initial.longitude)
    }
}
