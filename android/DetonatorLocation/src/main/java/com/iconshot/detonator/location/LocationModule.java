package com.iconshot.detonator.location;

import android.Manifest;
import android.content.Intent;
import android.content.pm.PackageManager;

import androidx.core.content.ContextCompat;

import com.google.android.gms.location.FusedLocationProviderClient;
import com.google.android.gms.location.LocationServices;
import com.google.android.gms.location.Priority;
import com.google.android.gms.tasks.CancellationTokenSource;
import com.iconshot.detonator.Detonator;
import com.iconshot.detonator.module.Module;

public class LocationModule extends Module {
    private FusedLocationProviderClient locationClient;

    public LocationModule(Detonator detonator) {
        super(detonator);
    }

    @Override
    public void setUp() {
        locationClient = LocationServices.getFusedLocationProviderClient(detonator.context);

        detonator.setRequestListener("com.iconshot.detonator.location::requestPermission", (promise, value, edge) -> {
            RequestPermissionOptions options = detonator.decode(value, RequestPermissionOptions.class);

            boolean permissionGranted = options.background
                    ? ContextCompat.checkSelfPermission(
                        detonator.context,
                        Manifest.permission.ACCESS_BACKGROUND_LOCATION
                    ) == PackageManager.PERMISSION_GRANTED
                    : ContextCompat.checkSelfPermission(
                        detonator.context,
                        Manifest.permission.ACCESS_FINE_LOCATION
                    ) == PackageManager.PERMISSION_GRANTED;

            if (permissionGranted) {
                promise.resolve(true);

                return;
            }

            LocationActivity.background = options.background;

            LocationActivity.permissionResultCallback = granted -> {
                promise.resolve(granted);
            };

            detonator.context.startActivity(new Intent(detonator.context, LocationActivity.class));
        });

        detonator.setRequestListener("com.iconshot.detonator.location::getLocation", (promise, value, edge) -> {
            GetLocationOptions options = detonator.decode(value, GetLocationOptions.class);

            CancellationTokenSource token = new CancellationTokenSource();

            Runnable timeoutRunnable = () -> {
                token.cancel();

                promise.reject("Location request timed out.");
            };

            detonator.uiHandler.postDelayed(timeoutRunnable, options.timeout);

            locationClient.getCurrentLocation(
                    options.accurate
                            ? Priority.PRIORITY_HIGH_ACCURACY
                            : Priority.PRIORITY_BALANCED_POWER_ACCURACY,
                    token.getToken()
            ).addOnSuccessListener(location -> {
                detonator.uiHandler.removeCallbacks(timeoutRunnable);

                token.cancel();

                if (location == null) {
                    promise.reject("Location not available.");

                    return;
                }

                if (!location.hasAccuracy()) {
                    promise.reject("Location lacks accuracy.");

                    return;
                }

                if (location.getAccuracy() > options.maxAccuracy) {
                    promise.reject("Location not accurate enough.");

                    return;
                }

                long age = System.currentTimeMillis() - location.getTime();

                if (age > options.maxAge) {
                    promise.reject("Location too old.");

                    return;
                }

                LocationData data = new LocationData();

                data.latitude = location.getLatitude();
                data.longitude = location.getLongitude();
                data.altitude = location.hasAltitude() ? location.getAltitude() : null;
                data.accuracy = location.hasAccuracy() ? location.getAccuracy() : null;
                data.speed = location.hasSpeed() ? location.getSpeed() : null;
                data.time = location.getTime();
                data.bearing = location.hasBearing() ? location.getBearing() : null;
                data.provider = location.getProvider();

                data.verticalAccuracy = location.hasVerticalAccuracy()
                        ? location.getVerticalAccuracyMeters()
                        : null;

                data.course = data.bearing;

                promise.resolve(data);
            }).addOnFailureListener(error -> {
                detonator.uiHandler.removeCallbacks(timeoutRunnable);

                token.cancel();

                promise.reject("Location not available.");
            });
        });
    }

    public static class RequestPermissionOptions {
        boolean background;
    }

    public static class GetLocationOptions {
        boolean accurate;
        int maxAge;
        double maxAccuracy;
        int timeout;
    }

    public static class LocationData {
        double latitude;
        double longitude;
        Double altitude;
        Float accuracy;
        Float speed;
        long time;
        Float bearing;
        String provider;
        Float verticalAccuracy;
        Float course;
    }
}
