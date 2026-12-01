package com.lucasdiogof.aprovaura

import com.google.android.play.agesignals.AgeSignalsAccessRequest
import com.google.android.play.agesignals.AgeSignalsManagerFactory
import com.google.android.play.agesignals.AgeSignalsRequest
import com.google.android.play.agesignals.model.AgeSignalsStatus
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// NAO usar enableEdgeToEdge() aqui: FlutterActivity nao e ComponentActivity (ver docs/release/ANDROID_EDGE_TO_EDGE.md).
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aprovaura/age_signals")
            .setMethodCallHandler { call, result ->
                if (call.method == "read") readAgeSignals(result) else result.notImplemented()
            }
    }

    /**
     * Play Age Signals (com.google.android.play:age-signals). Responde sempre um mapa: status
     * shared | not_shared | unavailable. Qualquer falha vira "unavailable" (Play Store antiga, app nao
     * instalado pela Play, rede...): o Dart nunca bloqueia por isso.
     */
    private fun readAgeSignals(result: MethodChannel.Result) {
        var answered = false
        fun reply(map: Map<String, Any?>) {
            if (!answered) {
                answered = true
                result.success(map)
            }
        }
        try {
            val manager = AgeSignalsManagerFactory.create(applicationContext)
            val access = AgeSignalsAccessRequest.builder().setActivity(this).build()
            manager.requestAgeSignalsAccess(access)
                .addOnSuccessListener { accessResult ->
                    if (accessResult.ageSignalsStatus() != AgeSignalsStatus.SHARED) {
                        reply(mapOf("status" to "not_shared"))
                        return@addOnSuccessListener
                    }
                    manager.checkAgeSignals(AgeSignalsRequest.builder().build())
                        .addOnSuccessListener { r ->
                            reply(
                                mapOf(
                                    "status" to if (r.ageLower() != null) "shared" else "not_shared",
                                    "lower" to r.ageLower(),
                                    "upper" to r.ageUpper(),
                                ),
                            )
                        }
                        .addOnFailureListener { reply(mapOf("status" to "unavailable")) }
                }
                .addOnFailureListener { reply(mapOf("status" to "unavailable")) }
        } catch (e: Exception) {
            reply(mapOf("status" to "unavailable"))
        }
    }
}
