package com.valentindelaunay.fakt

import android.Manifest
import android.app.NotificationManager
import android.content.pm.PackageManager
import android.os.Build
import com.google.firebase.messaging.FirebaseMessaging
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Inclus uniquement dans les builds configurés. L'accord donné sur Android
// antérieur à 13 passe aussi par le bouton d'activation de l'application.
class MainActivity : FlutterActivity() {
    private val consent by lazy { getSharedPreferences("myfakt_alerts", MODE_PRIVATE) }
    private var waiting: Pair<String, MethodChannel.Result>? = null
    private var generation = 0

    private fun allowed(): Boolean =
        (getSystemService(NOTIFICATION_SERVICE) as NotificationManager).areNotificationsEnabled()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fr.myfakt/fcm")
            .setMethodCallHandler { call, result ->
                val account = call.arguments as? String
                when {
                    call.method == "clear" -> {
                        generation++
                        waiting?.second?.success(null)
                        waiting = null
                        val active = consent.contains("owner")
                        consent.edit().clear().apply()
                        if (active) {
                            FirebaseMessaging.getInstance().deleteToken()
                                .addOnCompleteListener { result.success(null) }
                        } else result.success(null)
                    }
                    account.isNullOrBlank() -> result.success(null)
                    call.method == "canAsk" -> {
                        val enrolled = consent.getString("owner", null) == account
                        val refused = consent.getBoolean("asked", false) && !allowed()
                        result.success(!refused && !(enrolled && allowed()) &&
                            (allowed() || Build.VERSION.SDK_INT >= 33))
                    }
                    call.method == "refresh" -> {
                        if (consent.getString("owner", null) == account && allowed())
                            token(account, result)
                        else result.success(null)
                    }
                    call.method == "request" -> {
                        when {
                            waiting != null -> result.success(null)
                            allowed() -> token(account, result)
                            Build.VERSION.SDK_INT >= 33 -> {
                                waiting = account to result
                                consent.edit().putBoolean("asked", true).apply()
                                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 24856)
                            }
                            else -> result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code != 24856) return
        val (account, reply) = waiting ?: return
        waiting = null
        if (results.firstOrNull() == PackageManager.PERMISSION_GRANTED && allowed())
            token(account, reply)
        else reply.success(null)
    }

    // Le serveur MyFakt utilise les jetons FCM et non les identifiants FID.
    private fun token(account: String, reply: MethodChannel.Result) {
        val epoch = generation
        consent.edit().putString("owner", account).apply()
        FirebaseMessaging.getInstance().token.addOnCompleteListener { task ->
            reply.success(if (epoch == generation && task.isSuccessful && allowed()) task.result else null)
        }
    }
}
