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
 * WorkManager background worker that uploads `habits360_summary.json` to Google Drive
 * (either inside `Do7aHubSync` folder or `appDataFolder`) ONLY when internet is available
 * and the summary SHA-256 hash has changed since the last upload.
 */
class Do7aHubSyncWorker(
    context: Context,
    params: WorkerParameters
) : Worker(context, params) {

    override fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences("do7a_sync_prefs", Context.MODE_PRIVATE)
        val fileName = inputData.getString("fileName") ?: "habits360_summary.json"
        val content = inputData.getString("content") ?: return Result.failure()
        val hash = inputData.getString("hash") ?: ""
        val accessToken = inputData.getString("accessToken") ?: ""
        val useAppData = inputData.getBoolean("useAppDataFolder", false)

        val lastUploadedHash = prefs.getString("last_cloud_hash", "") ?: ""
        if (hash.isNotEmpty() && hash == lastUploadedHash) {
            // 0 KB data usage: unchanged summary hash
            return Result.success()
        }

        if (accessToken.isBlank()) {
            return Result.success()
        }

        return try {
            val existingFileId = findFileId(accessToken, fileName, useAppData)
            if (existingFileId != null) {
                updateDriveFile(accessToken, existingFileId, content)
            } else {
                val parentId = if (useAppData) {
                    "appDataFolder"
                } else {
                    findOrCreateFolder(accessToken, "Do7aHubSync")
                }
                createDriveFile(accessToken, fileName, content, parentId)
            }
            prefs.edit()
                .putString("last_cloud_hash", hash)
                .putLong("last_cloud_sync_ms", System.currentTimeMillis())
                .apply()
            Result.success()
        } catch (e: Exception) {
            if (runAttemptCount < 3) Result.retry() else Result.failure()
        }
    }

    private fun findFileId(token: String, fileName: String, useAppData: Boolean): String? {
        val spaces = if (useAppData) "appDataFolder" else "drive"
        val query = URLEncoder.encode("name='$fileName' and trashed=false", "UTF-8")
        val url = URL("https://www.googleapis.com/drive/v3/files?spaces=$spaces&q=$query&fields=files(id,name)&pageSize=1")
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

    private fun findOrCreateFolder(token: String, folderName: String): String? {
        val query = URLEncoder.encode(
            "name='$folderName' and mimeType='application/vnd.google-apps.folder' and trashed=false",
            "UTF-8"
        )
        val searchUrl = URL("https://www.googleapis.com/drive/v3/files?q=$query&fields=files(id,name)&pageSize=1")
        val searchConn = (searchUrl.openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            setRequestProperty("Authorization", "Bearer $token")
            connectTimeout = 10000
            readTimeout = 10000
        }
        try {
            if (searchConn.responseCode in 200..299) {
                val body = searchConn.inputStream.bufferedReader().use(BufferedReader::readText)
                val files = JSONObject(body).optJSONArray("files") ?: JSONArray()
                if (files.length() > 0) return files.getJSONObject(0).optString("id")
            }
        } finally {
            searchConn.disconnect()
        }

        val createUrl = URL("https://www.googleapis.com/drive/v3/files")
        val conn = (createUrl.openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            doOutput = true
            setRequestProperty("Authorization", "Bearer $token")
            setRequestProperty("Content-Type", "application/json; charset=UTF-8")
            connectTimeout = 10000
            readTimeout = 10000
        }
        return try {
            val payload = JSONObject()
                .put("name", folderName)
                .put("mimeType", "application/vnd.google-apps.folder")
                .toString()
            OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { it.write(payload) }
            if (conn.responseCode in 200..299) {
                val body = conn.inputStream.bufferedReader().use(BufferedReader::readText)
                JSONObject(body).optString("id")
            } else {
                null
            }
        } finally {
            conn.disconnect()
        }
    }

    private fun createDriveFile(token: String, fileName: String, content: String, parentId: String?) {
        val boundary = "-------Do7aHubSyncBoundary"
        val metadata = JSONObject().put("name", fileName).apply {
            if (!parentId.isNullOrBlank()) put("parents", JSONArray().put(parentId))
        }.toString()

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
            readTimeout = 15000
        }
        try {
            OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { it.write(multipartBody) }
            if (conn.responseCode !in 200..299) {
                val err = conn.errorStream?.let { InputStreamReader(it).readText() } ?: ""
                throw RuntimeException("Drive create failed (${conn.responseCode}): $err")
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
            readTimeout = 15000
        }
        try {
            OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { it.write(content) }
            if (conn.responseCode !in 200..299) {
                val err = conn.errorStream?.let { InputStreamReader(it).readText() } ?: ""
                throw RuntimeException("Drive update failed (${conn.responseCode}): $err")
            }
        } finally {
            conn.disconnect()
        }
    }
}
