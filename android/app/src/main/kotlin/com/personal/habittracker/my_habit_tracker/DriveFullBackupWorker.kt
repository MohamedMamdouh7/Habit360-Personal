package com.personal.habittracker.my_habit_tracker

import android.content.Context
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

/**
 * WorkManager background worker that backs up the full app state (`habit360_full_backup.json`)
 * to the user's hidden Google Drive `appDataFolder`, skipping uploads when unchanged (0 KB).
 */
class DriveFullBackupWorker(
    context: Context,
    params: WorkerParameters
) : Worker(context, params) {

    override fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences("drive_full_backup_prefs", Context.MODE_PRIVATE)
        val fileName = inputData.getString("fileName") ?: "habit360_full_backup.json"
        val content = inputData.getString("content") ?: return Result.failure()
        val hash = inputData.getString("hash") ?: ""
        val accessToken = inputData.getString("accessToken") ?: ""
        val force = inputData.getBoolean("force", false)

        val lastUploadedHash = prefs.getString("last_hash", "") ?: ""
        if (!force && hash.isNotEmpty() && hash == lastUploadedHash) {
            return Result.success()
        }
        if (accessToken.isBlank()) {
            return Result.success()
        }

        return try {
            val existingFileId = findAppDataFileId(accessToken, fileName)
            if (existingFileId != null) {
                updateDriveFile(accessToken, existingFileId, content)
            } else {
                createAppDataFile(accessToken, fileName, content)
            }
            prefs.edit()
                .putString("last_hash", hash)
                .putLong("last_sync_ms", System.currentTimeMillis())
                .apply()
            Result.success()
        } catch (_: Exception) {
            if (runAttemptCount < 3) Result.retry() else Result.failure()
        }
    }

    companion object {
        fun findAppDataFileId(token: String, fileName: String): String? {
            val query = URLEncoder.encode("name='$fileName' and trashed=false", "UTF-8")
            val url = URL("https://www.googleapis.com/drive/v3/files?spaces=appDataFolder&q=$query&fields=files(id,name,modifiedTime,size)&pageSize=1")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                setRequestProperty("Authorization", "Bearer $token")
                connectTimeout = 10000
                readTimeout = 10000
            }
            return try {
                if (conn.responseCode !in 200..299) null
                else {
                    val body = conn.inputStream.bufferedReader().use(BufferedReader::readText)
                    val files = JSONObject(body).optJSONArray("files") ?: JSONArray()
                    if (files.length() > 0) files.getJSONObject(0).optString("id") else null
                }
            } finally {
                conn.disconnect()
            }
        }

        fun fetchAppDataFileInfo(token: String, fileName: String): Map<String, Any?> {
            val query = URLEncoder.encode("name='$fileName' and trashed=false", "UTF-8")
            val url = URL("https://www.googleapis.com/drive/v3/files?spaces=appDataFolder&q=$query&fields=files(id,name,modifiedTime,size)&pageSize=1")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                setRequestProperty("Authorization", "Bearer $token")
                connectTimeout = 10000
                readTimeout = 10000
            }
            return try {
                if (conn.responseCode !in 200..299) {
                    mapOf("exists" to false)
                } else {
                    val body = conn.inputStream.bufferedReader().use(BufferedReader::readText)
                    val files = JSONObject(body).optJSONArray("files") ?: JSONArray()
                    if (files.length() > 0) {
                        val f = files.getJSONObject(0)
                        mapOf(
                            "exists" to true,
                            "modifiedTime" to f.optString("modifiedTime"),
                            "sizeBytes" to f.optString("size").toIntOrNull()
                        )
                    } else {
                        mapOf("exists" to false)
                    }
                }
            } finally {
                conn.disconnect()
            }
        }

        fun downloadAppDataFile(token: String, fileName: String): String? {
            val fileId = findAppDataFileId(token, fileName) ?: return null
            val url = URL("https://www.googleapis.com/drive/v3/files/$fileId?alt=media")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                setRequestProperty("Authorization", "Bearer $token")
                connectTimeout = 15000
                readTimeout = 20000
            }
            return try {
                if (conn.responseCode !in 200..299) null
                else conn.inputStream.bufferedReader(Charsets.UTF_8).use(BufferedReader::readText)
            } finally {
                conn.disconnect()
            }
        }

        private fun createAppDataFile(token: String, fileName: String, content: String) {
            val boundary = "-------Habit360FullBackupBoundary"
            val metadata = JSONObject()
                .put("name", fileName)
                .put("parents", JSONArray().put("appDataFolder"))
                .toString()

            val multipartBody = buildString {
                append("--$boundary\r\n")
                append("Content-Type: application/json; charset=UTF-8\r\n\r\n")
                append(metadata)
                append("\r\n--$boundary\r\n")
                append("Content-Type: application/json; charset=UTF-8\r\n\r\n")
                append(content)
                append("\r\n--$boundary--\r\n")
            }

            val url = URL("https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"
                doOutput = true
                setRequestProperty("Authorization", "Bearer $token")
                setRequestProperty("Content-Type", "multipart/related; boundary=$boundary")
                connectTimeout = 15000
                readTimeout = 20000
            }
            try {
                OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { it.write(multipartBody) }
                if (conn.responseCode !in 200..299) {
                    val err = conn.errorStream?.let { InputStreamReader(it).readText() } ?: ""
                    throw RuntimeException("Drive full backup create failed (${conn.responseCode}): $err")
                }
            } finally {
                conn.disconnect()
            }
        }

        private fun updateDriveFile(token: String, fileId: String, content: String) {
            val url = URL("https://www.googleapis.com/upload/drive/v3/files/$fileId?uploadType=media")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "PATCH"
                doOutput = true
                setRequestProperty("Authorization", "Bearer $token")
                setRequestProperty("Content-Type", "application/json; charset=UTF-8")
                connectTimeout = 15000
                readTimeout = 20000
            }
            try {
                OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { it.write(content) }
                if (conn.responseCode !in 200..299) {
                    val err = conn.errorStream?.let { InputStreamReader(it).readText() } ?: ""
                    throw RuntimeException("Drive full backup update failed (${conn.responseCode}): $err")
                }
            } finally {
                conn.disconnect()
            }
        }
    }
}
