package com.linkdrop.app

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "app.linkdrop/share"
    private var sharedData: Map<String, Any?>? = null
    private var flutterEngine: FlutterEngine? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)

        flutterEngine?.let { engine ->
            MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
                .invokeMethod("onSharedData", sharedData)
        }
    }

    private fun handleIntent(intent: Intent?) {
        when (intent?.action) {
            Intent.ACTION_SEND -> {
                if (intent.type == "text/plain") {
                    val text = intent.getStringExtra(Intent.EXTRA_TEXT)
                    if (!text.isNullOrEmpty()) {
                        val url = extractUrl(text) ?: text
                        sharedData = mapOf(
                            "type" to "url",
                            "data" to url,
                            "thumbnailPath" to null,
                            "title" to null,
                            "description" to null,
                            "folderId" to null,
                            "alreadySaved" to false
                        )
                    }
                }
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                val texts = intent.getStringArrayListExtra(Intent.EXTRA_TEXT)
                if (!texts.isNullOrEmpty()) {
                    val text = texts.first()
                    val url = extractUrl(text) ?: text
                    sharedData = mapOf(
                        "type" to "url",
                        "data" to url,
                        "thumbnailPath" to null,
                        "title" to null,
                        "description" to null,
                        "folderId" to null,
                        "alreadySaved" to false
                    )
                }
            }
        }
    }

    private fun extractUrl(text: String): String? {
        val pattern = Regex("https?://[^\\s<>\"{}|\\\\^`\\[\\]]+")
        return pattern.find(text)?.value
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        this.flutterEngine = flutterEngine

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSharedData" -> {
                        val data = sharedData
                        sharedData = null
                        result.success(data)
                    }
                    "clearSharedData" -> {
                        sharedData = null
                        result.success(null)
                    }
                    "saveFolders" -> {
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
