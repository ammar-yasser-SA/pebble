package com.happits.happits

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingLaunchAction: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureLaunchAction(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureLaunchAction(intent)
    }

    private fun captureLaunchAction(intent: Intent?) {
        val action = intent?.getStringExtra(EXTRA_WIDGET_ACTION)
        if (!action.isNullOrBlank()) {
            pendingLaunchAction = action
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WIDGET_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    val args = call.arguments as? Map<*, *>
                    val completed = (args?.get("completedCount") as? Number)?.toInt() ?: 0
                    val total = (args?.get("totalCount") as? Number)?.toInt() ?: 0
                    val percent = (args?.get("percent") as? Number)?.toInt() ?: 0
                    val dateLabel = args?.get("dateLabel") as? String ?: ""
                    val nextHabits = (args?.get("nextHabits") as? List<*>)
                        ?.mapNotNull { it as? String }
                        ?.take(3)
                        ?: emptyList()

                    val prefs = getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
                    prefs.edit()
                        .putBoolean("hasData", true)
                        .putInt("completedCount", completed)
                        .putInt("totalCount", total)
                        .putInt("percent", percent)
                        .putString("dateLabel", dateLabel)
                        .putString("nextHabits", nextHabits.joinToString("\n"))
                        .apply()

                    HappitsWidgetProvider.refreshAll(this)
                    result.success(null)
                }

                "clearWidget" -> {
                    val prefs = getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
                    prefs.edit().clear().apply()
                    HappitsWidgetProvider.refreshAll(this)
                    result.success(null)
                }

                "consumeLaunchAction" -> {
                    val action = pendingLaunchAction
                    pendingLaunchAction = null
                    result.success(action)
                }

                else -> result.notImplemented()
            }
        }
    }

    companion object {
        const val WIDGET_CHANNEL = "com.happits.happits/widget"
        const val WIDGET_PREFS = "happits_widget_prefs"
        const val EXTRA_WIDGET_ACTION = "happits_action"
    }
}
