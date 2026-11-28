package com.supersend.app

import android.graphics.Color
import android.os.Build
import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Draw the Flutter surface behind the Android system bars.
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // Prevent Android from adding an opaque contrast scrim behind
            // the gesture navigation handle.
            window.isNavigationBarContrastEnforced = false
            window.isStatusBarContrastEnforced = false
        }

        super.onCreate(savedInstanceState)
    }
}
