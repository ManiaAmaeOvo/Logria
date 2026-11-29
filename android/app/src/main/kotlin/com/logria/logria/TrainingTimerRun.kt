package com.logria.logria

internal data class TimerStep(val name: String, val seconds: Int, val tone: Int)

internal class TrainingTimerRun(
    val name: String,
    val language: String,
    val steps: List<TimerStep>,
) {
    var index = 0
        private set
    var state = "starting"
        private set
    var deadline = 0L
        private set
    private var pausedMillis = steps.first().seconds * 1000L

    val step: TimerStep get() = steps[index]

    fun resume(now: Long) {
        if (state != "starting" && state != "paused") return
        deadline = now + pausedMillis
        state = "running"
    }

    fun pause(now: Long) {
        if (state != "running") return
        pausedMillis = remaining(now)
        state = "paused"
    }

    // Advance from absolute, monotonic deadlines, including after a delayed callback.
    // If several steps elapsed while suspended, play only the most recent cue.
    fun advance(now: Long): Int? {
        if (state != "running" || now < deadline) return null
        while (index < steps.lastIndex) {
            val finished = step
            index++
            deadline += step.seconds * 1000L
            if (now < deadline) return finished.tone
        }
        state = "finished"
        return step.tone
    }

    fun remaining(now: Long): Long = when (state) {
        "finished" -> 0L
        "running" -> (deadline - now).coerceAtLeast(0L)
        else -> pausedMillis
    }

    fun snapshot(now: Long) = mapOf(
        "state" to state,
        "name" to name,
        "step" to step.name,
        "next" to steps.getOrNull(index + 1)?.name,
        "index" to index + 1,
        "count" to steps.size,
        "seconds" to ((remaining(now) + 999) / 1000).toInt(),
        "stepSeconds" to step.seconds,
    )
}
