package com.iconshot.detonator.location;

import android.Manifest;
import android.app.Activity;
import android.content.pm.PackageManager;
import android.os.Bundle;

import androidx.annotation.NonNull;
import androidx.core.app.ActivityCompat;

import java.util.function.Consumer;

public class LocationActivity extends Activity {
    public static Consumer<Boolean> permissionResultCallback;

    public static Boolean background;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        // activities get recreated on permission downgrade (e.g. Allow in use -> Don't allow)

        if (background == null) {
            finish();

            return;
        }

        if (background) {
            ActivityCompat.requestPermissions(
                    this,
                    new String[]{Manifest.permission.ACCESS_BACKGROUND_LOCATION},
                    100
            );
        } else {
            ActivityCompat.requestPermissions(
                    this,
                    new String[]{Manifest.permission.ACCESS_FINE_LOCATION},
                    100
            );
        }
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, @NonNull String[] permissions,
                                           @NonNull int[] grantResults) {
        boolean hasGrantedLocationPermission = grantResults[0] == PackageManager.PERMISSION_GRANTED;

        boolean permissionsGranted = hasGrantedLocationPermission;

        if (permissionResultCallback != null) {
            permissionResultCallback.accept(permissionsGranted);
        }

        finish();
    }
}