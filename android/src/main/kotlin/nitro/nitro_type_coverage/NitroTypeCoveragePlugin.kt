package nitro.nitro_type_coverage

import android.app.Activity
import android.app.Application
import android.os.Bundle
import io.flutter.embedding.engine.plugins.FlutterPlugin
import nitro.nitro_type_coverage_module.NitroTypeCoverageJniBridge
import nitro.tc_second_module.TcSecondJniBridge

/**
 * Engine-attach entry point: only the FlutterPlugin surface is used, which
 * DartNative's embedding also provides. The Activity comes from the
 * application's own lifecycle callbacks instead of Flutter's ActivityAware.
 */
class NitroTypeCoveragePlugin : FlutterPlugin {

    companion object {
        init {
            System.loadLibrary("nitro_type_coverage")
            System.loadLibrary("tc_second")
        }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        // Register the constructor factories once — instances are created on
        // demand when Dart calls getInstance(key).
        NitroTypeCoverageJniBridge.registerFactory({ NitroTypeCoverageImpl() }, binding.applicationContext)
        TcSecondJniBridge.registerFactory({ TcSecondImpl() }, binding.applicationContext)
        (binding.applicationContext as? Application)?.let(ActivityWatcher::watch)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        // Instance cleanup is driven by Dart's dispose() → destroy_instance.
    }
}

/** Tracks the foreground Activity via Application lifecycle callbacks. */
private object ActivityWatcher : Application.ActivityLifecycleCallbacks {
    private var watching = false
    private var activity: Activity? = null

    fun watch(app: Application) {
        if (watching) return
        watching = true
        app.registerActivityLifecycleCallbacks(this)
    }

    private fun attach(activity: Activity) {
        if (this.activity === activity) return
        this.activity = activity
        NitroTypeCoverageJniBridge.onActivityAttached(activity)
        TcSecondJniBridge.onActivityAttached(activity)
    }

    override fun onActivityStarted(activity: Activity) = attach(activity)
    override fun onActivityResumed(activity: Activity) = attach(activity)

    override fun onActivityDestroyed(activity: Activity) {
        if (this.activity !== activity) return
        this.activity = null
        NitroTypeCoverageJniBridge.onActivityDetached()
        TcSecondJniBridge.onActivityDetached()
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
    override fun onActivityPaused(activity: Activity) {}
    override fun onActivityStopped(activity: Activity) {}
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
}
