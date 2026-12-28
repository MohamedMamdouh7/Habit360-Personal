package com.personal.habittracker.my_habit_tracker

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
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

class MainActivity : FlutterFragmentActivity() {
    private val widgetChannel = "com.personal.habittracker/widget"
    private val do7aChannel = "com.personal.habittracker/do7a_sync"
    private val pickFolderRequestCode = 4072
    private var pendingFolderResult: MethodChannel.Result? = null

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

                    else -> result.notImplemented()
                }
            }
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
