import CoreLocation

import Detonator

public class LocationGetter: NSObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    
    private let promise: RequestPromise
    private let options: GetLocationOptions
    
    private var timeoutTimer: Timer?
    private var fulfillTimer: Timer?
    
    private var ended: Bool = false
    
    public var onEnded: (() -> Void)!

    init(_ promise: RequestPromise, _ options: GetLocationOptions) {
        self.promise = promise
        self.options = options
        
        super.init()

        locationManager.delegate = self
    }
    
    public func run() -> Void {
        timeoutTimer = Timer.scheduledTimer(
            withTimeInterval: TimeInterval(options.timeout) / 1000.0,
            repeats: false
        ) { _ in
            self.timeoutTimer?.invalidate()
            
            self.promise.reject("Location request timed out.")
            
            self.end()
        }
        
        locationManager.requestLocation()
    }
    
    private func end() -> Void {
        ended = true
        
        onEnded()
    }
    
    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if ended {
            return
        }
        
        timeoutTimer?.invalidate()
        
        fulfillTimer?.invalidate()
        
        fulfillTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { _ in
            guard let location = locations.last else {
                self.promise.reject("Location not available.")
                
                self.end()
                
                return
            }
            
            if location.horizontalAccuracy < 0 {
                self.promise.reject("Location lacks accuracy.")
                
                self.end()
                
                return
            }
            
            if Double(location.horizontalAccuracy) > self.options.maxAccuracy {
                self.promise.reject("Location not accurate enough.")
                
                self.end()
                
                return
            }
            
            let age = Int(Date().timeIntervalSince1970 * 1000) - Int(location.timestamp.timeIntervalSince1970 * 1000)
            
            if age > self.options.maxAge {
                self.promise.reject("Location too old.")
                
                self.end()
                
                return
            }
            
            let data = LocationData(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                altitude: location.verticalAccuracy < 0 ? nil : location.altitude,
                accuracy: location.horizontalAccuracy,
                speed: location.speed >= 0 ? location.speed : nil,
                time: Int(location.timestamp.timeIntervalSince1970 * 1000),
                bearing: location.course >= 0 ? location.course : nil,
                provider: "Apple",
                verticalAccuracy: location.verticalAccuracy >= 0 ? location.verticalAccuracy : nil,
                course: location.course >= 0 ? location.course : nil,
            )
            
            self.promise.resolve(data)
            
            self.end()
        }
    }
    
    // either update or failure will happen, not both
    
    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if ended {
            return
        }
        
        timeoutTimer?.invalidate()
        
        promise.reject("Location not available.")
        
        end()
    }
}
