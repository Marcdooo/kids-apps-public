package com.marcdooo.hangman

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** The app needs nothing from the device except the "Our apps" links (StoreLauncher). */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        StoreLauncher.register(this, flutterEngine)
    }
}
