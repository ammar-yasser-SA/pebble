package com.happits.happits

import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingLaunchAction: String? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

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

    private fun isCurrentlyOnline(): Boolean {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return true
        val active = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(active) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 1. Native Home Screen Widget MethodChannel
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

                "isOnline" -> {
                    result.success(isCurrentlyOnline())
                }

                else -> result.notImplemented()
            }
        }

        // 2. Real-time Android Connectivity EventChannel
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CONNECTIVITY_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                if (cm == null || events == null) return

                events.success(isCurrentlyOnline())

                val callback = object : ConnectivityManager.NetworkCallback() {
                    override fun onAvailable(network: Network) {
                        mainHandler.post { events.success(true) }
                    }

                    override fun onLost(network: Network) {
                        mainHandler.post { events.success(isCurrentlyOnline()) }
                    }

                    override fun onCapabilitiesChanged(
                        network: Network,
                        networkCapabilities: NetworkCapabilities
                    ) {
                        val hasNet = networkCapabilities.hasCapability(
                            NetworkCapabilities.NET_CAPABILITY_INTERNET
                        )
                        mainHandler.post { events.success(hasNet) }
                    }
                }
                networkCallback = callback
                try {
                    cm.registerDefaultNetworkCallback(callback)
                } catch (_: Exception) {
                    // Fallback: initial state was already emitted.
                }
            }

            override fun onCancel(arguments: Any?) {
                val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                networkCallback?.let { cb ->
                    try {
                        cm?.unregisterNetworkCallback(cb)
                    } catch (_: Exception) {}
                }
                networkCallback = null
            }
        })
    }

    override fun onDestroy() {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        networkCallback?.let { cb ->
            try {
                cm?.unregisterNetworkCallback(cb)
            } catch (_: Exception) {}
        }
        networkCallback = null
        super.onDestroy()
    }

    companion object {
        const val WIDGET_CHANNEL = "com.happits.happits/widget"
        const val CONNECTIVITY_CHANNEL = "com.happits.happits/connectivity"
        const val WIDGET_PREFS = "happits_widget_prefs"
        const val EXTRA_WIDGET_ACTION = "happits_action"
    }
}
