package com.ptries.ews.ews_mobile

import android.app.*
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

class RiverMonitor : Service() {
    private val worker = Executors.newSingleThreadScheduledExecutor()
    private val previous = mutableMapOf<String, String>()
    @Volatile private var active = false
    private val manager get() = getSystemService(NOTIFICATION_SERVICE) as NotificationManager

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val settings = intent?.getStringExtra("settings") ?: return START_NOT_STICKY
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel("monitor", "Pemantauan sungai", NotificationManager.IMPORTANCE_LOW))
            manager.createNotificationChannel(NotificationChannel("river_alerts", "Peringatan sungai", NotificationManager.IMPORTANCE_HIGH))
        }
        startForeground(1, NotificationCompat.Builder(this, "monitor")
            .setSmallIcon(android.R.drawable.ic_menu_compass).setContentTitle("Pemantauan sungai aktif")
            .setOngoing(true).build())
        if (!active) {
            active = true
            val config = JSONObject(settings)
            worker.scheduleWithFixedDelay({ runCatching { poll(config) } }, 0, 15, TimeUnit.SECONDS)
        }
        return START_NOT_STICKY
    }

    private fun read(config: JSONObject, path: String): JSONObject? {
        val connection = URL(config.getString("url") + path).openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 5000
            connection.readTimeout = 5000
            connection.instanceFollowRedirects = false
            connection.setRequestProperty("Authorization", "Bearer " + config.getString("token"))
            if (connection.responseCode == 401) { active = false; stopSelf() }
            if (connection.responseCode != 200) return null
            return connection.inputStream.bufferedReader().use { JSONObject(it.readText()) }
        } finally { connection.disconnect() }
    }

    private fun poll(config: JSONObject) {
        val mode = config.getString("mode")
        val names = config.getJSONObject("stations")
        val limits = JSONObject(getSharedPreferences("river", MODE_PRIVATE).getString("limits", "{}") ?: "{}")
        val rain = runCatching { read(config, "/api/rainfall/today?mode=$mode")?.optJSONObject("last_hour") }.getOrNull()
        for (id in names.keys()) {
            if (!active) return
            val name = names.getString(id)
            val mm = rain?.optDouble(id) ?: Double.NaN
            if (mm.isFinite()) publish("$id-rain", name, mode, when {
                mm >= 10 -> "Hujan lebat"
                mm >= 1 -> "Hujan ringan"
                mm > 0 -> "Gerimis"
                else -> ""
            })
            val data = runCatching { read(config, "/api/latest?mode=$mode&node_id=$id") }.getOrNull() ?: continue
            val height = data.optDouble("water_level")
            val limit = limits.optDouble(id)
            if (height.isFinite() && limit > 0) publish("$id-water", name, mode, when {
                height > limit -> "Bahaya: air melebihi talut"
                height >= limit * 0.8 -> "Air mendekati talut"
                else -> ""
            })
        }
    }

    private fun publish(key: String, name: String, mode: String, status: String) {
        if (!active || previous[key] == status) return
        if (status.isEmpty() || status == "Hujan ringan") { previous[key] = status; return }
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)
            != android.content.pm.PackageManager.PERMISSION_GRANTED) return
        manager.notify(key, 2, NotificationCompat.Builder(this, "river_alerts")
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setContentTitle(if (mode == "SIMULATION") "Simulasi · $name" else name)
            .setContentText(status).setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDefaults(NotificationCompat.DEFAULT_ALL).setAutoCancel(true).setContentIntent(open).build())
        previous[key] = status
    }

    override fun onDestroy() {
        active = false
        worker.shutdownNow()
        super.onDestroy()
    }
}
