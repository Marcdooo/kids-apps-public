package com.marcdooo.tinytransit

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Opens this app's page, or the list of all apps of the same developer, in the Amazon Appstore.
 * Tries the Appstore's own link first and the web link second; never throws.
 */
object StoreLauncher {
    fun register(activity: Activity, engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "marcdooo/store")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                } else {
                    val id = call.argument<String>("package") ?: ""
                    val all = call.argument<Boolean>("all") ?: false
                    result.success(open(activity, id, all))
                }
            }
    }

    private fun open(activity: Activity, id: String, all: Boolean): Boolean {
        if (!Regex("[A-Za-z0-9_.]+").matches(id)) return false
        val extra = if (all) "&showAll=1" else ""
        val links = listOf(
            "amzn://apps/android?p=$id$extra",
            "https://www.amazon.com/gp/mas/dl/android?p=$id$extra",
        )
        for (link in links) {
            try {
                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(link))
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                activity.startActivity(intent)
                return true
            } catch (e: Exception) {
                // try the next link
            }
        }
        return false
    }
}
