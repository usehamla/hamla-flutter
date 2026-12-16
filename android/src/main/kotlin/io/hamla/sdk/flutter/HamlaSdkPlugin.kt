package io.hamla.sdk.flutter

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.hamla.sdk.Hamla

/** Passes the Dart `Hamla` calls to Hamla's Android SDK, unchanged. */
class HamlaSdkPlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler,
    ActivityAware,
    PluginRegistry.NewIntentListener,
    PluginRegistry.RequestPermissionsResultListener {

    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private var binding: ActivityPluginBinding? = null
    private var pendingPermission: MethodChannel.Result? = null

    override fun onAttachedToEngine(flutter: FlutterPlugin.FlutterPluginBinding) {
        context = flutter.applicationContext
        channel = MethodChannel(flutter.binaryMessenger, "io.hamla.sdk")
        channel.setMethodCallHandler(this)
        flutter.platformViewRegistry.registerViewFactory(SLOT_VIEW_TYPE, SlotFactory(channel))
    }

    override fun onDetachedFromEngine(flutter: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val businessId = call.argument<String>("businessId")
                    ?: return result.error("bad_arguments", "Hamla.start needs a business id", null)
                val apiBase = call.argument<String>("apiBase")
                val debugLogs = call.argument<Boolean>("debugLogs") ?: false
                // A Flutter app is one Activity; its pages come from Hamla.observer.
                Hamla.autoScreens = false
                if (apiBase != null) Hamla.init(context, businessId, apiBase, debugLogs) else Hamla.init(context, businessId, debugLogs = debugLogs)
                // Dart starts after the first screen: count a tap that launched the app.
                binding?.activity?.let { Hamla.handleIntent(it, it.intent) }
                result.success(null)
            }
            "identify" -> {
                Hamla.identify(call.argument("userId"), call.argument("email"), call.argument("phone"), call.argument("name"))
                result.success(null)
            }
            "track" -> {
                val event = call.argument<String>("event") ?: return result.error("bad_arguments", "Hamla.track needs an event name", null)
                Hamla.track(event, call.argument<Map<String, Any?>>("properties") ?: emptyMap())
                result.success(null)
            }
            "installId" -> result.success(Hamla.installId())
            "screen" -> {
                val name = call.argument<String>("name") ?: return result.error("bad_arguments", "Hamla.screen needs a name", null)
                Hamla.screen(name, call.argument("link"))
                result.success(null)
            }
            "reset" -> {
                Hamla.reset()
                result.success(null)
            }
            "setPushEnabled" -> {
                Hamla.setPushEnabled(call.argument<Boolean>("enabled") ?: true)
                result.success(null)
            }
            "pushEnabled" -> result.success(Hamla.pushEnabled)
            "setMessageTheme" -> {
                Hamla.setMessageTheme(
                    accent = call.argument("accent"), onAccent = call.argument("onAccent"), surface = call.argument("surface"),
                    text = call.argument("text"), muted = call.argument("muted"), font = call.argument("font"), radius = call.argument("radius"),
                )
                result.success(null)
            }
            "setLinkHandler" -> {
                // Taps are read on the UI thread, where the channel must be called.
                Hamla.setLinkHandler(if (call.argument<Boolean>("on") == true) { url -> channel.invokeMethod("link", url) } else null)
                result.success(null)
            }
            "requestPushPermission" -> requestPermission(result)
            "doctor" -> {
                // The doctor reads settings and saved state; keep it off the UI thread.
                // The answer must go back on the main thread, also when no screen is attached.
                Thread {
                    val report = Hamla.doctor()
                    Handler(Looper.getMainLooper()).post { result.success(mapOf("ok" to report.ok, "text" to report.toString())) }
                }.start()
            }
            else -> result.notImplemented()
        }
    }

    private fun requestPermission(result: MethodChannel.Result) {
        val activity: Activity? = binding?.activity
        val needsAsking = Hamla.isStarted && Build.VERSION.SDK_INT >= 33 && activity != null &&
            activity.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        if (!needsAsking || pendingPermission != null) {
            result.success(Hamla.notificationsAllowed())
            return
        }
        pendingPermission = result
        Hamla.requestPushPermission(activity!!)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray): Boolean {
        if (requestCode != Hamla.PERMISSION_REQUEST_CODE) return false
        pendingPermission?.success(Hamla.notificationsAllowed())
        pendingPermission = null
        return true
    }

    override fun onNewIntent(intent: Intent): Boolean {
        binding?.activity?.let { Hamla.handleIntent(it, intent) }
        return false
    }

    override fun onAttachedToActivity(activityBinding: ActivityPluginBinding) {
        binding = activityBinding
        activityBinding.addOnNewIntentListener(this)
        activityBinding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivity() {
        binding?.removeOnNewIntentListener(this)
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
    }

    override fun onReattachedToActivityForConfigChanges(activityBinding: ActivityPluginBinding) = onAttachedToActivity(activityBinding)
    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()
}

private const val SLOT_VIEW_TYPE = "io.hamla.sdk/slot"

/** `HamlaSlot('name')` in Dart: a native [HamlaSlotView] whose height Dart follows. */
private class SlotFactory(private val channel: MethodChannel) :
    io.flutter.plugin.platform.PlatformViewFactory(io.flutter.plugin.common.StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): io.flutter.plugin.platform.PlatformView {
        val name = ((args as? Map<*, *>)?.get("name") as? String).orEmpty()
        val slot = io.hamla.sdk.HamlaSlotView(context, name)
        slot.onHeightChange = { height -> channel.invokeMethod("slotHeight", mapOf("id" to viewId, "height" to height.toDouble())) }
        return object : io.flutter.plugin.platform.PlatformView {
            override fun getView(): android.view.View = slot
            override fun dispose() { slot.onHeightChange = null }
        }
    }
}
