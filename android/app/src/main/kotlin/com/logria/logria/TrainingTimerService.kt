package com.logria.logria

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class TrainingTimerService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val boundary = Runnable { advance() }
    private var wakeLock: PowerManager.WakeLock? = null
    private val notifications get() = getSystemService(NotificationManager::class.java)

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val timer = run
        if (intent?.action == STOP || timer == null) {
            stopTimer()
        } else if (timer.state == "starting") {
            try {
                createChannel(timer)
                startForeground(NOTIFICATION_ID, notification(timer))
                instance = this
                resumeTimer()
            } catch (error: RuntimeException) {
                android.util.Log.e("TrainingTimerService", "Could not start timer", error)
                failure = true
                stopTimer()
            }
        }
        return START_NOT_STICKY
    }

    private fun resumeTimer() {
        val timer = run ?: return
        if (timer.state != "paused" && timer.state != "starting") return
        val power = getSystemService(PowerManager::class.java)
        wakeLock = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Logria:TrainingTimer")
            .apply { acquire(MAX_SECONDS * 1000L + 5000) }
        timer.resume(SystemClock.elapsedRealtime())
        schedule(timer)
        notifications.notify(NOTIFICATION_ID, notification(timer))
    }

    private fun pauseTimer() {
        advance()
        val timer = run ?: return
        if (timer.state != "running") return
        timer.pause(SystemClock.elapsedRealtime())
        releaseScheduling()
        notifications.notify(NOTIFICATION_ID, notification(timer))
    }

    private fun advance() {
        val timer = run ?: return
        if (timer.state != "running") return
        val tone = timer.advance(SystemClock.elapsedRealtime()) ?: return schedule(timer)
        TrainingTimerAudio.play(tone)
        if (timer.state == "finished") {
            finishService()
        } else {
            schedule(timer)
            notifications.notify(NOTIFICATION_ID, notification(timer))
        }
    }

    private fun schedule(timer: TrainingTimerRun) {
        handler.removeCallbacks(boundary)
        handler.postDelayed(boundary, timer.remaining(SystemClock.elapsedRealtime()))
    }

    private fun releaseScheduling() {
        handler.removeCallbacks(boundary)
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
    }

    private fun stopTimer() {
        run = null
        finishService()
    }

    private fun finishService() {
        releaseScheduling()
        // Detach before stopSelf so a new start cannot accidentally address this run.
        if (instance === this) instance = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        releaseScheduling()
        if (instance === this) {
            instance = null
            run = null
        }
        super.onDestroy()
    }

    private fun createChannel(timer: TrainingTimerRun) {
        if (Build.VERSION.SDK_INT >= 26) {
            notifications.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    if (timer.language == "zh") "训练计时器" else "Training timer",
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
        }
    }

    private fun notification(timer: TrainingTimerRun): Notification {
        val zh = timer.language == "zh"
        val running = timer.state == "running"
        val contentIntent = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val stopIntent = PendingIntent.getService(
            this, 1, Intent(this, TrainingTimerService::class.java).setAction(STOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL_ID)
            else @Suppress("DEPRECATION") Notification.Builder(this)
        builder.setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(timer.name)
            .setContentText(
                if (timer.state == "paused") {
                    if (zh) "已暂停 · ${timer.step.name}" else "Paused · ${timer.step.name}"
                } else {
                    "${timer.index + 1}/${timer.steps.size} · ${timer.step.name}"
                },
            )
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_STOPWATCH)
            .setContentIntent(contentIntent)
            .addAction(
                Notification.Action.Builder(
                    null,
                    if (zh) "结束" else "Stop",
                    stopIntent,
                ).build(),
            )
        if (Build.VERSION.SDK_INT >= 31) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        if (running) {
            builder.setWhen(System.currentTimeMillis() + timer.remaining(SystemClock.elapsedRealtime()))
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
        }
        return builder.build()
    }

    companion object {
        private const val CHANNEL_ID = "training_timer"
        private const val NOTIFICATION_ID = 7401
        private const val STOP = "com.logria.logria.timer.STOP"
        private const val MAX_SECONDS = 24 * 60 * 60
        private const val MAX_STEPS = 1000
        private var instance: TrainingTimerService? = null
        private var run: TrainingTimerRun? = null
        private var failure = false

        internal fun handle(activity: MainActivity, call: MethodCall, result: MethodChannel.Result) {
            try {
                when (call.method) {
                    "start" -> start(activity, call)
                    "status" -> {
                        if (failure) {
                            failure = false
                            result.error("timer", "Could not start the training timer service", null)
                            return
                        }
                        val timer = run
                        if (timer?.state == "running" && SystemClock.elapsedRealtime() >= timer.deadline) {
                            instance?.advance()
                        }
                        result.success(run?.snapshot(SystemClock.elapsedRealtime()))
                        return
                    }
                    "pause" -> instance?.pauseTimer()
                    "resume" -> instance?.resumeTimer()
                    "stop" -> {
                        val service = instance
                        if (service != null) service.stopTimer() else run = null
                    }
                    "preview" -> {
                        val tone = call.argument<Int>("tone")
                        require(tone != null && tone in 0 until TrainingTimerAudio.count)
                        check(TrainingTimerAudio.play(tone)) { "Could not play timer cue" }
                    }
                    else -> {
                        result.notImplemented()
                        return
                    }
                }
                result.success(null)
            } catch (error: RuntimeException) {
                result.error("timer", error.message, null)
            }
        }

        private fun start(activity: MainActivity, call: MethodCall) {
            check(run == null || run?.state == "finished") { "A timer is already running" }
            val name = call.argument<String>("name")
            val inputs = call.argument<List<Map<String, Any>>>("steps")
            require(!name.isNullOrBlank() && inputs != null && inputs.size in 1..MAX_STEPS)
            val steps = inputs.map { input ->
                val label = input["name"] as? String
                val seconds = input["seconds"] as? Int
                val tone = input["tone"] as? Int
                require(!label.isNullOrBlank() && seconds != null && seconds in 1..MAX_SECONDS)
                require(tone != null && tone in 0 until TrainingTimerAudio.count)
                TimerStep(label, seconds, tone)
            }
            require(steps.sumOf { it.seconds } <= MAX_SECONDS)
            val previous = run
            failure = false
            run = TrainingTimerRun(name, call.argument<String>("language") ?: "en", steps)
            try {
                val intent = Intent(activity, TrainingTimerService::class.java)
                if (Build.VERSION.SDK_INT >= 26) activity.startForegroundService(intent)
                else activity.startService(intent)
            } catch (error: RuntimeException) {
                run = previous
                throw error
            }
            if (Build.VERSION.SDK_INT >= 33 &&
                activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
            ) {
                val prefs = activity.getPreferences(MODE_PRIVATE)
                if (!prefs.getBoolean("timerNotificationPrompted", false)) {
                    prefs.edit().putBoolean("timerNotificationPrompted", true).apply()
                    try {
                        activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7402)
                    } catch (error: RuntimeException) {
                        android.util.Log.w("TrainingTimerService", "Could not request notifications", error)
                    }
                }
            }
        }
    }
}
