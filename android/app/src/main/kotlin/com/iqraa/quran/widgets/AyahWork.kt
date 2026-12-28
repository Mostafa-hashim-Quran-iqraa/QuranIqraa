package com.iqraa.quran.widgets

import android.content.Context
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.time.ZonedDateTime
import java.util.concurrent.TimeUnit
import kotlin.random.Random

/** Changes the ayah when its time comes, and is there again after the phone restarts. */
class AyahWork(context: Context, parameters: WorkerParameters) : Worker(context, parameters) {
    override fun doWork(): Result {
        refresh(applicationContext, ExistingWorkPolicy.APPEND_OR_REPLACE)
        return Result.success()
    }

    companion object {
        private const val NAME = "ayah"

        /**
         * Brings the ayah up to now, shows it, and sets the next change. The app's opening and the widgets call it
         * too, so a change that the system held back is caught up.
         */
        fun refresh(context: Context, policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE) {
            val ayahs = Ayahs.of(context)
            val state = WidgetStore.of(context).change { it.turned(ZonedDateTime.now(), ayahs, Random) }
            HomeWidgets.draw(context)
            plan(context, state, policy)
        }

        private fun plan(context: Context, state: WidgetState, policy: ExistingWorkPolicy) {
            val work = WorkManager.getInstance(context)
            val at = state.nextAt
            if (at == null || !HomeWidgets.any(context, WidgetKind.AYAH)) {
                if (policy == ExistingWorkPolicy.REPLACE) work.cancelUniqueWork(NAME)
                return
            }
            val wait = (at - System.currentTimeMillis()).coerceAtLeast(0)
            val request = OneTimeWorkRequestBuilder<AyahWork>().setInitialDelay(wait, TimeUnit.MILLISECONDS).build()
            work.enqueueUniqueWork(NAME, policy, request)
        }
    }
}
