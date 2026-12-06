//
//  LocationService.swift
//  smpl-widgets
//
//  Created by Nitish on 7/1/26.
//

import SwiftUI
import Combine
import CoreLocation
import WidgetKit

final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
	private let locationManager = CLLocationManager()
	@Published var authorizationStatus: CLAuthorizationStatus?

	override init() {
		super.init()
		locationManager.delegate = self
		locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
		authorizationStatus = locationManager.authorizationStatus
	}

	func requestPermission() {
		locationManager.requestWhenInUseAuthorization()
	}

	func refreshAuthorizationStatus() {
		updateAuthorizationStatus(locationManager.authorizationStatus)
	}

	func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
		updateAuthorizationStatus(manager.authorizationStatus)
	}

	private func updateAuthorizationStatus(_ newStatus: CLAuthorizationStatus) {
		guard authorizationStatus != newStatus else {
			return
		}

		let hadStatus = authorizationStatus != nil
		authorizationStatus = newStatus

		if hadStatus {
			WidgetCenter.shared.reloadTimelines(ofKind: "WeatherWidget")
		}
	}
}
