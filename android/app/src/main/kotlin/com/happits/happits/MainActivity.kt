package com.happits.happits

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.SoundPool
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
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private val loadedSounds = mutableSetOf<Int>()
    private var pendingSoundName: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureLaunchAction(intent)
        initSoundPool()
    }

    private fun initSoundPool() {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val pool = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(attrs)
            .build()
        pool.setOnLoadCompleteListener { sp, sampleId, status ->
            if (status == 0) {
                loadedSounds.add(sampleId)
                val queued = pendingSoundName
                if (queued != null && soundIds[queued] == sampleId) {
                    pendingSoundName = null
                    sp.play(sampleId, 0.72f, 0.72f, 1, 0, 1.0f)
                }
            }
        }
        soundIds["open"] = pool.load(this, R.raw.pebble_open, 1)
        soundIds["add"] = pool.load(this, R.raw.pebble_add, 1)
        soundIds["check"] = pool.load(this, R.raw.pebble_check, 1)
        soundIds["complete"] = pool.load(this, R.raw.pebble_complete, 1)
        soundPool = pool
    }

    private fun playPebbleSound(name: String) {
        val sp = soundPool ?: return
        val id = soundIds[name] ?: return
        if (loadedSounds.contains(id)) {
            sp.play(id, 0.72f, 0.72f, 1, 0, 1.0f)
        } else {
            pendingSoundName = name
        }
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

                "playSound" -> {
                    val name = call.arguments as? String
                    if (!name.isNullOrBlank()) {
                        playPebbleSound(name)
                    }
                    result.success(null)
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
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        loadedSounds.clear()
        super.onDestroy()
    }

    companion object {
        const val WIDGET_CHANNEL = "com.happits.happits/widget"
        const val CONNECTIVITY_CHANNEL = "com.happits.happits/connectivity"
        const val WIDGET_PREFS = "happits_widget_prefs"
        const val EXTRA_WIDGET_ACTION = "happits_action"
    }
}
