package com.personal.habittracker.my_habit_tracker

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.net.Uri
import android.os.Build
import android.text.Layout
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import android.view.KeyEvent
import android.view.WindowManager
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin
import androidx.documentfile.provider.DocumentFile
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.workDataOf
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    private val widgetChannel = "com.personal.habittracker/widget"
    private val do7aChannel = "com.personal.habittracker/do7a_sync"
    private val deviceChannelName = "com.personal.habittracker/device"
    private val pickFolderRequestCode = 4072
    private var pendingFolderResult: MethodChannel.Result? = null
    private var deviceMethodChannel: MethodChannel? = null
    private var volumeCountingEnabled = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannel)
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences("habit_widget_prefs", Context.MODE_PRIVATE)
                when (call.method) {
                    "updateWidget" -> {
                        try {
                            prefs.edit()
                                .putString("title", call.argument<String>("title") ?: "عاداتي اليوم")
                                .putString("subtitle", call.argument<String>("subtitle") ?: "0 / 0")
                                .putInt("doneCount", call.argument<Int>("doneCount") ?: 0)
                                .putInt("totalCount", call.argument<Int>("totalCount") ?: 0)
                                .putString("pending", call.argument<String>("pending") ?: "")
                                .putString("topHabitId", call.argument<String>("topHabitId") ?: "")
                                .putString("topHabitTitle", call.argument<String>("topHabitTitle") ?: "")
                                .apply()

                            val manager = AppWidgetManager.getInstance(this)
                            val ids = manager.getAppWidgetIds(
                                ComponentName(this, HabitWidgetProvider::class.java)
                            )
                            HabitWidgetProvider.updateAll(this, manager, ids)
                        } catch (_: Exception) {}
                        result.success(null)
                    }

                    "consumePendingWidgetCompletions" -> {
                        try {
                            val raw = prefs.getString("completedQueue", "") ?: ""
                            if (raw.isNotEmpty()) {
                                prefs.edit().remove("completedQueue").apply()
                                result.success(raw.split(",").filter { it.isNotBlank() })
                            } else {
                                result.success(emptyList<String>())
                            }
                        } catch (_: Exception) {
                            result.success(emptyList<String>())
                        }
                    }

                    "updateTasbihWidget" -> {
                        try {
                            val tPrefs = getSharedPreferences(
                                TasbihWidgetProvider.PREFS_NAME,
                                Context.MODE_PRIVATE
                            )
                            tPrefs.edit()
                                .putString("habitId", call.argument<String>("habitId") ?: "")
                                .putString("title", call.argument<String>("title") ?: "تسبيح سريع")
                                .putString("dhikr", call.argument<String>("dhikr") ?: "")
                                .putInt("remaining", call.argument<Int>("remaining") ?: 0)
                                .putInt("target", call.argument<Int>("target") ?: 0)
                                .apply()
                            val manager = AppWidgetManager.getInstance(this)
                            val ids = manager.getAppWidgetIds(
                                ComponentName(this, TasbihWidgetProvider::class.java)
                            )
                            TasbihWidgetProvider.updateAll(this, manager, ids)
                        } catch (_: Exception) {}
                        result.success(null)
                    }

                    "consumePendingTasbihTaps" -> {
                        try {
                            val tPrefs = getSharedPreferences(
                                TasbihWidgetProvider.PREFS_NAME,
                                Context.MODE_PRIVATE
                            )
                            val raw = tPrefs.getString("tapQueue", "{}") ?: "{}"
                            tPrefs.edit().remove("tapQueue").apply()
                            val json = JSONObject(raw)
                            val map = HashMap<String, Int>()
                            val keys = json.keys()
                            while (keys.hasNext()) {
                                val k = keys.next()
                                val v = json.optInt(k, 0)
                                if (v > 0) map[k] = v
                            }
                            result.success(map)
                        } catch (_: Exception) {
                            result.success(emptyMap<String, Int>())
                        }
                    }

                    "consumeLaunchRoute" -> {
                        val route = intent?.getStringExtra("launch_route")
                        if (!route.isNullOrBlank()) {
                            intent?.removeExtra("launch_route")
                            result.success(route)
                        } else {
                            result.success(null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        deviceMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            deviceChannelName
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "setKeepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            try {
                                if (enabled) {
                                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                                } else {
                                    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                                }
                            } catch (_: Exception) {}
                        }
                        result.success(null)
                    }

                    "setVolumeCountingEnabled" -> {
                        volumeCountingEnabled = call.argument<Boolean>("enabled") ?: false
                        result.success(null)
                    }

                    "playTasbihTick" -> {
                        val style = call.argument<String>("style") ?: "softBead"
                        try {
                            if (style == "system") {
                                val am = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                                am?.playSoundEffect(AudioManager.FX_KEY_CLICK, 0.5f)
                            } else if (style == "softBead") {
                                playSoftWoodBeadTick()
                            }
                        } catch (_: Exception) {}
                        result.success(null)
                    }

                    "exportArabicPdf" -> {
                        val fileName = call.argument<String>("fileName") ?: "habit360_report.pdf"
                        val title = call.argument<String>("title") ?: "تقرير عاداتي"
                        val subtitle = call.argument<String>("subtitle") ?: ""
                        val lines = call.argument<List<String>>("lines") ?: emptyList()
                        try {
                            val path = renderArabicPdf(fileName, title, subtitle, lines)
                            result.success(path)
                        } catch (_: Exception) {
                            result.success(null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, do7aChannel)
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences("do7a_sync_prefs", Context.MODE_PRIVATE)
                when (call.method) {
                    "pickSafFolder" -> {
                        try {
                            pendingFolderResult = result
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                                addFlags(
                                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                                        Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
                                )
                            }
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, pickFolderRequestCode)
                        } catch (_: Exception) {
                            pendingFolderResult = null
                            result.success(null)
                        }
                    }

                    "getSafFolderName" -> {
                        try {
                            val uriStr = prefs.getString("saf_folder_uri", null)
                            if (uriStr.isNullOrBlank()) {
                                result.success(null)
                            } else {
                                val doc = DocumentFile.fromTreeUri(this, Uri.parse(uriStr))
                                result.success(doc?.name ?: "Do7aHubSync")
                            }
                        } catch (_: Exception) {
                            result.success(null)
                        }
                    }

                    "clearSafFolder" -> {
                        try {
                            prefs.edit().remove("saf_folder_uri").apply()
                        } catch (_: Exception) {}
                        result.success(null)
                    }

                    "writeLocalSummary" -> {
                        val fileName = call.argument<String>("fileName") ?: "habits360_summary.json"
                        val content = call.argument<String>("content") ?: ""
                        val uriStr = prefs.getString("saf_folder_uri", null)
                        if (uriStr.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        try {
                            val rootDoc = DocumentFile.fromTreeUri(this, Uri.parse(uriStr))
                            if (rootDoc == null || !rootDoc.canWrite()) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                            // Write inside Do7aHubSync subfolder if not already inside it
                            val targetDir = if (rootDoc.name == "Do7aHubSync") {
                                rootDoc
                            } else {
                                rootDoc.findFile("Do7aHubSync")
                                    ?: rootDoc.createDirectory("Do7aHubSync")
                                    ?: rootDoc
                            }
                            val existing = targetDir.findFile(fileName)
                            val targetFile = existing
                                ?: targetDir.createFile("application/json", fileName)
                            if (targetFile == null) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                            contentResolver.openOutputStream(targetFile.uri, "wt")?.use { out ->
                                out.write(content.toByteArray(Charsets.UTF_8))
                                out.flush()
                            }
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "enqueueCloudSync" -> {
                        try {
                            val fileName = call.argument<String>("fileName") ?: "habits360_summary.json"
                            val content = call.argument<String>("content") ?: ""
                            val hash = call.argument<String>("hash") ?: ""
                            val accessToken = call.argument<String>("accessToken") ?: ""
                            val useAppDataFolder = call.argument<Boolean>("useAppDataFolder") ?: false

                            val constraints = Constraints.Builder()
                                .setRequiredNetworkType(NetworkType.CONNECTED)
                                .build()

                            val request = OneTimeWorkRequestBuilder<Do7aHubSyncWorker>()
                                .setConstraints(constraints)
                                .setInputData(
                                    workDataOf(
                                        "fileName" to fileName,
                                        "content" to content,
                                        "hash" to hash,
                                        "accessToken" to accessToken,
                                        "useAppDataFolder" to useAppDataFolder
                                    )
                                )
                                .build()

                            WorkManager.getInstance(this).enqueueUniqueWork(
                                "do7a_hub_summary_sync",
                                ExistingWorkPolicy.REPLACE,
                                request
                            )
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "enqueueFullDriveBackup" -> {
                        try {
                            val fileName = call.argument<String>("fileName") ?: "habit360_full_backup.json"
                            val content = call.argument<String>("content") ?: ""
                            val hash = call.argument<String>("hash") ?: ""
                            val accessToken = call.argument<String>("accessToken") ?: ""
                            val force = call.argument<Boolean>("force") ?: false

                            val constraints = Constraints.Builder()
                                .setRequiredNetworkType(NetworkType.CONNECTED)
                                .build()

                            val request = OneTimeWorkRequestBuilder<DriveFullBackupWorker>()
                                .setConstraints(constraints)
                                .setInputData(
                                    workDataOf(
                                        "fileName" to fileName,
                                        "content" to content,
                                        "hash" to hash,
                                        "accessToken" to accessToken,
                                        "force" to force
                                    )
                                )
                                .build()

                            WorkManager.getInstance(this).enqueueUniqueWork(
                                "habit360_full_drive_backup",
                                ExistingWorkPolicy.REPLACE,
                                request
                            )
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "restoreFullDriveBackup" -> {
                        val fileName = call.argument<String>("fileName") ?: "habit360_full_backup.json"
                        val accessToken = call.argument<String>("accessToken") ?: ""
                        if (accessToken.isBlank()) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            val data = try {
                                DriveFullBackupWorker.downloadAppDataFile(accessToken, fileName)
                            } catch (_: Exception) {
                                null
                            }
                            runOnUiThread { result.success(data) }
                        }.start()
                    }

                    "getDriveBackupInfo" -> {
                        val fileName = call.argument<String>("fileName") ?: "habit360_full_backup.json"
                        val accessToken = call.argument<String>("accessToken") ?: ""
                        if (accessToken.isBlank()) {
                            result.success(mapOf("exists" to false))
                            return@setMethodCallHandler
                        }
                        Thread {
                            val info = try {
                                DriveFullBackupWorker.fetchAppDataFileInfo(accessToken, fileName)
                            } catch (_: Exception) {
                                mapOf("exists" to false)
                            }
                            runOnUiThread { result.success(info) }
                        }.start()
                    }

                    "writeLocalFullBackup" -> {
                        val fileName = call.argument<String>("fileName") ?: "habit360_full_backup.json"
                        val content = call.argument<String>("content") ?: ""
                        val uriStr = prefs.getString("saf_folder_uri", null)
                        if (uriStr.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        try {
                            val rootDoc = DocumentFile.fromTreeUri(this, Uri.parse(uriStr))
                            if (rootDoc == null || !rootDoc.canWrite()) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                            val targetDir = rootDoc.findFile("Habit360Backups")
                                ?: rootDoc.createDirectory("Habit360Backups")
                                ?: rootDoc
                            val existing = targetDir.findFile(fileName)
                            val targetFile = existing
                                ?: targetDir.createFile("application/json", fileName)
                            if (targetFile == null) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                            contentResolver.openOutputStream(targetFile.uri, "wt")?.use { out ->
                                out.write(content.toByteArray(Charsets.UTF_8))
                                out.flush()
                            }
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun playSoftWoodBeadTick() {
        Thread {
            try {
                val sampleRate = 22050
                val numSamples = (sampleRate * 0.038).toInt() // ~38ms soft bead click
                val buffer = ShortArray(numSamples)
                for (i in 0 until numSamples) {
                    val t = i.toDouble() / sampleRate
                    val env = exp(-t * 115.0)
                    val tone = 0.65 * sin(2.0 * PI * 920.0 * t) +
                        0.35 * sin(2.0 * PI * 1480.0 * t)
                    buffer[i] = (tone * env * 12000.0).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                }
                val track = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(sampleRate)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setBufferSizeInBytes(buffer.size * 2)
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .build()
                track.write(buffer, 0, buffer.size)
                track.play()
                Thread.sleep(60)
                track.release()
            } catch (_: Exception) {}
        }.start()
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (volumeCountingEnabled &&
            (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            deviceMethodChannel?.invokeMethod("onVolumeButton", null)
            return true
        }
        return super.onKeyDown(keyCode, event)
    }

    private fun buildRtlLayout(text: String, paint: TextPaint, width: Int): StaticLayout {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            StaticLayout.Builder.obtain(text, 0, text.length, paint, width)
                .setAlignment(Layout.Alignment.ALIGN_NORMAL)
                .setTextDirection(TextDirectionHeuristics.FIRSTSTRONG_RTL)
                .setLineSpacing(4f, 1.15f)
                .setIncludePad(true)
                .build()
        } else {
            @Suppress("DEPRECATION")
            StaticLayout(text, paint, width, Layout.Alignment.ALIGN_NORMAL, 1.15f, 4f, true)
        }
    }

    private fun renderArabicPdf(
        fileName: String,
        title: String,
        subtitle: String,
        lines: List<String>
    ): String {
        val pageWidth = 595
        val pageHeight = 842
        val margin = 40
        val contentWidth = pageWidth - (margin * 2)

        val titlePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#0D2537")
            textSize = 18f
            isFakeBoldText = true
        }
        val subtitlePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#00796B")
            textSize = 11.5f
            isFakeBoldText = true
        }
        val bodyPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#1E293B")
            textSize = 11.5f
        }
        val rulePaint = Paint().apply {
            color = Color.parseColor("#CBD5E1")
            strokeWidth = 1f
        }

        val doc = PdfDocument()
        var pageNum = 1
        var page = doc.startPage(PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNum).create())
        var canvas = page.canvas
        var y = margin.toFloat()

        val titleLayout = buildRtlLayout(title, titlePaint, contentWidth)
        canvas.save()
        canvas.translate(margin.toFloat(), y)
        titleLayout.draw(canvas)
        canvas.restore()
        y += titleLayout.height + 8f

        if (subtitle.isNotBlank()) {
            val subLayout = buildRtlLayout(subtitle, subtitlePaint, contentWidth)
            canvas.save()
            canvas.translate(margin.toFloat(), y)
            subLayout.draw(canvas)
            canvas.restore()
            y += subLayout.height + 10f
        }

        canvas.drawLine(margin.toFloat(), y, (pageWidth - margin).toFloat(), y, rulePaint)
        y += 14f

        for (line in lines) {
            if (line.isBlank()) {
                y += 8f
                continue
            }
            val lineLayout = buildRtlLayout(line, bodyPaint, contentWidth)
            if (y + lineLayout.height > pageHeight - margin) {
                doc.finishPage(page)
                pageNum++
                page = doc.startPage(
                    PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNum).create()
                )
                canvas = page.canvas
                y = margin.toFloat()
            }
            canvas.save()
            canvas.translate(margin.toFloat(), y)
            lineLayout.draw(canvas)
            canvas.restore()
            y += lineLayout.height + 6f
        }

        doc.finishPage(page)
        val outFile = File(cacheDir, fileName)
        FileOutputStream(outFile).use { fos ->
            doc.writeTo(fos)
        }
        doc.close()
        return outFile.absolutePath
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == pickFolderRequestCode) {
            val callback = pendingFolderResult
            pendingFolderResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val uri = data.data!!
                try {
                    val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    contentResolver.takePersistableUriPermission(uri, flags)
                } catch (_: Exception) {}
                val prefs = getSharedPreferences("do7a_sync_prefs", Context.MODE_PRIVATE)
                prefs.edit().putString("saf_folder_uri", uri.toString()).apply()
                val doc = DocumentFile.fromTreeUri(this, uri)
                callback?.success(doc?.name ?: "Do7aHubSync")
            } else {
                callback?.success(null)
            }
        }
    }
}
