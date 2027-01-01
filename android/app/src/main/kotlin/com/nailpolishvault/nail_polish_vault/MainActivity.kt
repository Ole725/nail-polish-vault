package com.nailpolishvault.nail_polish_vault

import android.annotation.SuppressLint
import android.app.Dialog
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.ViewGroup
import android.view.Window
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File

class MainActivity : FlutterActivity() {
    private val shareChannelName = "com.nailpolishvault/share"
    private val urlReaderChannelName = "com.nailpolishvault/url_reader"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            shareChannelName,
        ).setMethodCallHandler { call, result ->
            if (call.method == "shareFile") {
                val path = call.argument<String>("path")
                val mimeType = call.argument<String>("mimeType") ?: "application/zip"
                val subject = call.argument<String>("subject") ?: "Nail Polish Vault Backup"
                val text = call.argument<String>("text") ?: ""

                if (path.isNullOrEmpty()) {
                    result.error("INVALID_PATH", "File path is empty", null)
                    return@setMethodCallHandler
                }

                try {
                    val file = File(path)
                    val uri = FileProvider.getUriForFile(
                        this,
                        "${applicationContext.packageName}.fileprovider",
                        file,
                    )
                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = mimeType
                        putExtra(Intent.EXTRA_STREAM, uri)
                        putExtra(Intent.EXTRA_SUBJECT, subject)
                        putExtra(Intent.EXTRA_TEXT, text)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    startActivity(Intent.createChooser(intent, subject))
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SHARE_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            urlReaderChannelName,
        ).setMethodCallHandler { call, result ->
            if (call.method == "extractProductPage") {
                val url = call.argument<String>("url")
                if (url.isNullOrBlank()) {
                    result.success(null)
                    return@setMethodCallHandler
                }
                runOnUiThread {
                    openWebViewExtractor(url, result)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun openWebViewExtractor(url: String, result: MethodChannel.Result) {
        var finished = false
        val mainHandler = Handler(Looper.getMainLooper())
        val dialog = Dialog(this, android.R.style.Theme_Black_NoTitleBar_Fullscreen)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)

        fun dp(v: Int): Int = TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            v.toFloat(),
            resources.displayMetrics,
        ).toInt()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.BLACK)
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
        }

        // Dark OLED top bar with Cancel + "Daten übernehmen"
        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(Color.parseColor("#111111"))
            setPadding(dp(12), dp(10), dp(12), dp(10))
        }

        val cancelBtn = Button(this).apply {
            text = "Abbrechen"
            isAllCaps = false
            setTextColor(Color.parseColor("#D0D0D8"))
            setBackgroundColor(Color.TRANSPARENT)
            setPadding(dp(8), dp(6), dp(8), dp(6))
        }

        val titleView = TextView(this).apply {
            text = "Produktseite wird geladen…"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            maxLines = 1
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginStart = dp(8)
                marginEnd = dp(8)
            }
        }

        val captureBtn = Button(this).apply {
            text = "Übernehmen"
            isAllCaps = false
            setTextColor(Color.WHITE)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#116B4F"))
                cornerRadius = dp(12).toFloat()
            }
            setPadding(dp(14), dp(8), dp(14), dp(8))
        }

        header.addView(cancelBtn)
        header.addView(titleView)
        header.addView(captureBtn)

        val progressBar = ProgressBar(
            this,
            null,
            android.R.attr.progressBarStyleHorizontal,
        ).apply {
            max = 100
            progress = 15
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(3),
            )
        }

        val webView = WebView(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                0,
                1f,
            )
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.loadsImagesAutomatically = true
            settings.mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
            settings.useWideViewPort = true
            settings.loadWithOverviewMode = true
        }

        root.addView(header)
        root.addView(progressBar)
        root.addView(webView)
        dialog.setContentView(root)

        fun complete(payload: String?) {
            if (finished) return
            finished = true
            mainHandler.removeCallbacksAndMessages(null)
            try {
                webView.stopLoading()
                webView.destroy()
            } catch (_: Exception) {
            }
            try {
                if (dialog.isShowing) dialog.dismiss()
            } catch (_: Exception) {
            }
            result.success(payload)
        }

        // Read-only DOM + Shopify JSON metadata extractor (runs in user's real WebView)
        val extractJs = """
            (function() {
              try {
                var out = {
                  url: window.location.href || '',
                  title: document.title || '',
                  jsonLd: [],
                  meta: {},
                  images: [],
                  currency: '',
                  visiblePrice: '',
                  shopifyJson: null
                };
                var scripts = document.querySelectorAll('script[type="application/ld+json"]');
                for (var i = 0; i < scripts.length; i++) {
                  var txt = (scripts[i].textContent || '').trim();
                  if (txt) out.jsonLd.push(txt);
                }
                var metas = document.querySelectorAll('meta[property], meta[name]');
                for (var j = 0; j < metas.length; j++) {
                  var key = (metas[j].getAttribute('property') || metas[j].getAttribute('name') || '').toLowerCase();
                  var val = metas[j].getAttribute('content') || '';
                  if (key && val && (key.indexOf('og:') === 0 || key.indexOf('product:') === 0 || key.indexOf('twitter:') === 0 || key === 'description')) {
                    if (!out.meta[key]) out.meta[key] = val;
                  }
                }
                if (window.Shopify && window.Shopify.currency && window.Shopify.currency.active) {
                  out.currency = String(window.Shopify.currency.active);
                }
                var priceSel = document.querySelector('[itemprop="price"], .price__regular .price-item, .product__price, [data-product-price], .price');
                if (priceSel) {
                  out.visiblePrice = (priceSel.getAttribute('content') || priceSel.textContent || '').trim().slice(0, 60);
                }
                var seen = {};
                function addImgSrc(rawSrc) {
                  if (!rawSrc || out.images.length >= 24) return;
                  var src = String(rawSrc).trim();
                  if (!src || src.indexOf('data:') === 0 || src.toLowerCase().indexOf('.svg') !== -1 || src.toLowerCase().indexOf('.gif') !== -1) return;
                  if (src.indexOf('//') === 0) src = 'https:' + src;
                  var low = src.toLowerCase();
                  if (low.indexOf('logo') !== -1 || low.indexOf('icon') !== -1 || low.indexOf('sprite') !== -1 || low.indexOf('avatar') !== -1 || low.indexOf('flag') !== -1 || low.indexOf('badge') !== -1) return;
                  if (!seen[src]) {
                    seen[src] = true;
                    out.images.push(src);
                  }
                }
                function bestFromSrcset(ss) {
                  if (!ss) return '';
                  var parts = String(ss).split(',');
                  var last = parts[parts.length - 1] || '';
                  return last.trim().split(/\s+/)[0] || '';
                }
                // Prioritize images inside main/product gallery containers first
                var mainImgs = document.querySelectorAll('main img, [class*="product"] img, [class*="gallery"] img, [class*="media"] img, img');
                for (var k = 0; k < mainImgs.length && out.images.length < 24; k++) {
                  var el = mainImgs[k];
                  var w = el.naturalWidth || el.width || 0;
                  var src = el.currentSrc || bestFromSrcset(el.getAttribute('srcset') || el.getAttribute('data-srcset')) || el.getAttribute('data-src') || el.getAttribute('src') || '';
                  var low = src.toLowerCase();
                  if (w >= 120 || low.indexOf('bottle') !== -1 || low.indexOf('swatch') !== -1 || low.indexOf('hand') !== -1 || low.indexOf('nail') !== -1 || low.indexOf('pdp') !== -1 || low.indexOf('cdn/shop') !== -1) {
                    addImgSrc(src);
                  }
                }
                // Synchronous same-origin Shopify product JSON read when on a /products/<handle> page
                var path = (window.location.pathname || '').replace(/\/+$/, '');
                if (path.indexOf('/products/') !== -1 && path.indexOf('.json') === -1) {
                  try {
                    var xhr = new XMLHttpRequest();
                    xhr.open('GET', window.location.origin + path + '.json', false);
                    xhr.send(null);
                    if (xhr.status === 200 && xhr.responseText && xhr.responseText.charAt(0) === '{') {
                      out.shopifyJson = xhr.responseText;
                    }
                  } catch (e) {}
                }
                return JSON.stringify(out);
              } catch (err) {
                return JSON.stringify({ error: String(err) });
              }
            })();
        """.trimIndent()

        fun decodeJsStringResult(raw: String?): String? {
            if (raw == null || raw == "null") return null
            return try {
                // evaluateJavascript returns a JSON-encoded string literal
                JSONObject("{\"v\":$raw}").optString("v", null)
            } catch (_: Exception) {
                null
            }
        }

        fun hasRichProductData(jsonStr: String): Boolean {
            return try {
                val obj = JSONObject(jsonStr)
                val title = obj.optString("title", "").lowercase()
                // Never auto-close on a challenge / security check page
                if (title.contains("just a moment") ||
                    title.contains("verify") ||
                    title.contains("captcha") ||
                    title.contains("attention required")
                ) {
                    return false
                }
                val hasShopify = !obj.isNull("shopifyJson") && obj.optString("shopifyJson").length > 50
                val ld = obj.optJSONArray("jsonLd")
                val hasProductLd = ld != null && (0 until ld.length()).any {
                    ld.optString(it).contains("\"Product\"")
                }
                val imgs = obj.optJSONArray("images")
                val hasImgs = imgs != null && imgs.length() > 0
                hasShopify || (hasProductLd && hasImgs)
            } catch (_: Exception) {
                false
            }
        }

        fun triggerCapture(autoOnly: Boolean) {
            if (finished) return
            webView.evaluateJavascript(extractJs) { raw ->
                val decoded = decodeJsStringResult(raw)
                if (decoded != null) {
                    if (!autoOnly || hasRichProductData(decoded)) {
                        complete(decoded)
                    }
                } else if (!autoOnly) {
                    complete(null)
                }
            }
        }

        cancelBtn.setOnClickListener { complete(null) }
        captureBtn.setOnClickListener { triggerCapture(autoOnly = false) }
        dialog.setOnCancelListener { complete(null) }

        webView.webChromeClient = object : WebChromeClient() {
            override fun onProgressChanged(view: WebView?, newProgress: Int) {
                progressBar.progress = newProgress
                if (newProgress >= 95) {
                    titleView.text = view?.title?.take(36) ?: "Produktseite geladen"
                }
            }
        }

        webView.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(
                view: WebView?,
                request: WebResourceRequest?,
            ): Boolean = false

            override fun onPageFinished(view: WebView?, finishedUrl: String?) {
                super.onPageFinished(view, finishedUrl)
                titleView.text = view?.title?.take(36) ?: "Produktseite geladen"
                // Wait briefly for JS product gallery/meta hydration, then auto-extract if clean
                mainHandler.postDelayed({ triggerCapture(autoOnly = true) }, 900)
                mainHandler.postDelayed({ triggerCapture(autoOnly = true) }, 2400)
            }
        }

        dialog.show()
        webView.loadUrl(url)
    }
}
