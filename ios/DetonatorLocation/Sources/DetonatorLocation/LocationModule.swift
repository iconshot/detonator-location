import Foundation
import UIKit
import CoreLocation

import Detonator

public class LocationModule: Module, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    
    private var requestPermissionPromise: RequestPromise?
    private var requestPermissionBackground: Bool?
    private var requestPermissionTimer: Timer?
    
    private var locationGetters: [LocationGetter] = []
    
    public override func setUp() -> Void {
        locationManager.delegate = self
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(self.permissionDialogOpened),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(self.permissionDialogClosed),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        detonator.setRequestListener("com.iconshot.detonator.location::requestPermission") { promise, value, edge in
            let options: RequestPermissionOptions = self.detonator.decode(value)!
            
            let status = CLLocationManager.authorizationStatus()
            
            if options.background {
                if status == .authorizedAlways {
                    promise.resolve(true)
                    
                    return
                }
            } else {
                if status == .authorizedWhenInUse || status == .authorizedAlways {
                    promise.resolve(true)
                    
                    return
                }
            }
            
            if status == .denied || status == .restricted {
                promise.resolve(false)
                
                return
            }
            
            self.requestPermissionPromise = promise
            self.requestPermissionBackground = options.background
            
            if options.background {
                self.locationManager.requestAlwaysAuthorization()
                
                self.requestPermissionTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { _ in
                    self.resolveBackgroundRequestPermissionIfDialogNotOpened()
                }
            } else {
                self.locationManager.requestWhenInUseAuthorization()
            }
        }
        
        detonator.setRequestListener("com.iconshot.detonator.location::getLocation") { promise, value, edge in
            let options: GetLocationOptions = self.detonator.decode(value)!
                        
            let locationGetter = LocationGetter(promise, options)
            
            self.locationGetters.append(locationGetter)
                        
            locationGetter.onEnded = {
                self.locationGetters.removeAll { $0 === locationGetter }
            }
            
            locationGetter.run()
        }
    }
    
    @objc private func permissionDialogOpened() {
        guard let requestPermissionPromise = self.requestPermissionPromise else {
            return
        }
        
        self.requestPermissionTimer?.invalidate()
        
        self.requestPermissionTimer = nil
    }
    
    @objc private func permissionDialogClosed() {
        guard
            let requestPermissionPromise = self.requestPermissionPromise,
            let requestPermissionBackground = self.requestPermissionBackground
        else {
            return
        }
        
        let status = CLLocationManager.authorizationStatus()
        
        let granted = requestPermissionBackground
        ? status == .authorizedAlways
        : status == .authorizedWhenInUse || status == .authorizedAlways
        
        requestPermissionPromise.resolve(granted)
        
        self.requestPermissionPromise = nil
        self.requestPermissionBackground = nil
    }
    
    private func resolveBackgroundRequestPermissionIfDialogNotOpened() {
        guard let requestPermissionPromise = self.requestPermissionPromise else {
            return
        }
        
        requestPermissionPromise.resolve(false)
        
        self.requestPermissionTimer?.invalidate()
        
        self.requestPermissionPromise = nil
        self.requestPermissionBackground = nil
        self.requestPermissionTimer = nil
    }
}

private struct RequestPermissionOptions: Decodable {
    let background: Bool
}

public struct GetLocationOptions: Decodable {
    let accurate: Bool
    let maxAge: Int
    let maxAccuracy: Double
    let timeout: Int
}

public struct LocationData: Encodable {
    let latitude: Double
    let longitude: Double
    let altitude: Double?
    let accuracy: Double?
    let speed: Double?
    let time: Int
    let bearing: Double?
    let provider: String?
    let verticalAccuracy: Double?
    let course: Double?
}
