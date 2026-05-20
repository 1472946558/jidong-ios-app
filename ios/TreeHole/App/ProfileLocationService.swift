import Combine
import CoreLocation
import Foundation

@MainActor
final class ProfileLocationService: NSObject, ObservableObject {
    struct ResolvedLocation: Equatable {
        let city: String
        let latitude: Double
        let longitude: Double
        let horizontalAccuracy: Double
    }

    @Published private(set) var isLocating = false
    @Published private(set) var statusText = "可直接获取当前城市"
    @Published private(set) var lastResolvedCity: String?
    @Published private(set) var lastResolvedLocation: ResolvedLocation?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var onLocationResolved: ((ResolvedLocation) -> Void)?
    private var onAuthorizationChanged: ((CLAuthorizationStatus) -> Void)?

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var needsSettingsRedirect: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    var authorizationTitle: String {
        switch authorizationStatus {
        case .notDetermined:
            return "还未选择"
        case .authorizedAlways, .authorizedWhenInUse:
            return "定位已开启"
        case .restricted:
            return "系统限制中"
        case .denied:
            return "定位已关闭"
        @unknown default:
            return "状态未知"
        }
    }

    var authorizationDetail: String {
        switch authorizationStatus {
        case .notDetermined:
            return "点击下方按钮后会弹出系统定位授权，用来补齐同城和附近推荐。"
        case .authorizedAlways, .authorizedWhenInUse:
            if let lastResolvedCity, !lastResolvedCity.isEmpty {
                return "最近一次已经定位到 \(lastResolvedCity)，返回前台会继续刷新。"
            }
            return "系统定位已打开，继续点击可重新同步当前城市。"
        case .restricted:
            return "当前设备限制了定位能力，只能先手动填写城市或稍后在系统设置里调整。"
        case .denied:
            return "从系统设置返回后会自动重试定位，避免回流中断。"
        @unknown default:
            return "暂时无法判断系统定位状态。"
        }
    }

    func refreshAuthorizationStatus() {
        let servicesEnabled = CLLocationManager.locationServicesEnabled()
        let status = manager.authorizationStatus
        authorizationStatus = servicesEnabled ? status : .restricted

        guard !isLocating else { return }

        switch authorizationStatus {
        case .notDetermined:
            statusText = "可直接获取当前城市"
        case .authorizedAlways, .authorizedWhenInUse:
            if let lastResolvedCity, !lastResolvedCity.isEmpty {
                statusText = "已定位到 \(lastResolvedCity)"
            } else {
                statusText = "系统定位已开启，可同步当前城市。"
            }
        case .restricted:
            statusText = servicesEnabled ? "当前设备限制了定位权限。" : "系统定位服务未开启，请先在系统设置里打开。"
        case .denied:
            statusText = "定位权限未开启，请允许“悸动”访问你的位置信息。"
        @unknown default:
            statusText = "暂时无法获取定位权限状态。"
        }
    }

    func requestCurrentCity(
        onAuthorizationChanged: ((CLAuthorizationStatus) -> Void)? = nil,
        onResolved: @escaping (ResolvedLocation) -> Void
    ) {
        self.onAuthorizationChanged = onAuthorizationChanged

        guard CLLocationManager.locationServicesEnabled() else {
            authorizationStatus = .restricted
            statusText = "系统定位服务未开启，请先在系统设置里打开。"
            isLocating = false
            onAuthorizationChanged?(.restricted)
            return
        }

        onLocationResolved = onResolved
        let status = manager.authorizationStatus
        authorizationStatus = status
        onAuthorizationChanged?(status)

        switch status {
        case .notDetermined:
            isLocating = true
            statusText = "正在请求定位权限…"
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            requestOneShotLocation()
        case .restricted, .denied:
            statusText = "定位权限未开启，请允许“悸动”访问你的位置信息。"
        @unknown default:
            statusText = "暂时无法获取定位权限状态。"
        }
    }

    private func requestOneShotLocation() {
        isLocating = true
        statusText = "正在定位当前城市…"
        manager.requestLocation()
    }

    private func resolveCity(from location: CLLocation) {
        geocoder.cancelGeocode()
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            DispatchQueue.main.async {
                guard let self else { return }

                if let error {
                    self.isLocating = false
                    self.statusText = "定位成功，但城市解析失败：\(error.localizedDescription)"
                    return
                }

                guard let placemark = placemarks?.first else {
                    self.isLocating = false
                    self.statusText = "定位成功，但没拿到城市信息。"
                    return
                }

                let resolvedCity =
                    placemark.locality ??
                    placemark.subAdministrativeArea ??
                    placemark.administrativeArea ??
                    placemark.name

                guard let resolvedCity, !resolvedCity.isEmpty else {
                    self.isLocating = false
                    self.statusText = "定位成功，但没拿到可用城市。"
                    return
                }

                let resolvedLocation = ResolvedLocation(
                    city: resolvedCity,
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    horizontalAccuracy: location.horizontalAccuracy
                )

                self.lastResolvedCity = resolvedCity
                self.lastResolvedLocation = resolvedLocation
                self.statusText = "已定位到 \(resolvedCity)"
                self.isLocating = false
                self.onLocationResolved?(resolvedLocation)
            }
        }
    }
}

extension ProfileLocationService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus
            onAuthorizationChanged?(manager.authorizationStatus)
            switch manager.authorizationStatus {
            case .authorizedAlways, .authorizedWhenInUse:
                requestOneShotLocation()
            case .restricted, .denied:
                isLocating = false
                statusText = "定位权限未开启，请允许“悸动”访问你的位置信息。"
            case .notDetermined:
                break
            @unknown default:
                isLocating = false
                statusText = "暂时无法获取定位权限状态。"
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            Task { @MainActor in
                isLocating = false
                statusText = "已经拿到定位回调，但没有有效坐标。"
            }
            return
        }

        Task { @MainActor in
            resolveCity(from: location)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            isLocating = false
            statusText = "定位失败：\(error.localizedDescription)"
        }
    }
}
