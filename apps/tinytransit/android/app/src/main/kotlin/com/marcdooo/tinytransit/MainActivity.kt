package com.marcdooo.tinytransit

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** Only the link to the Amazon Appstore (store page and "more apps") needs native code. */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        StoreLauncher.register(this, flutterEngine)
    }
}
