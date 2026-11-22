package com.fzy.pangbao

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.os.Process
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button

/**
 * Android LAUNCHER 隐私门闩：同意前不起 FlutterEngine。
 * 仅加载本地 asset 隐私政策；禁止网络加载。
 */
class PrivacyConsentActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // 已同意：直达 Flutter 主界面，不闪门闩内容。
        if (PrivacyPolicyConsentPrefs.isAccepted(this)) {
            openMainAndFinish()
            return
        }

        setContentView(R.layout.activity_privacy_consent)

        val web = findViewById<WebView>(R.id.privacy_web)
        configureLocalOnlyWebView(web)
        // 仅本地 asset，不触达远程 URL。
        web.loadUrl("file:///android_asset/privacy-policy.html")

        findViewById<Button>(R.id.btn_decline).setOnClickListener { declineAndExit() }
        findViewById<Button>(R.id.btn_accept).setOnClickListener { acceptAndContinue() }
    }

    /** 系统返回等同不同意并退出。 */
    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        declineAndExit()
    }

    /** 本地离线 WebView：禁 JS、禁网络，拦截一切非 file 导航。 */
    private fun configureLocalOnlyWebView(web: WebView) {
        web.settings.apply {
            javaScriptEnabled = false
            blockNetworkLoads = true
            allowFileAccess = true
            allowContentAccess = false
            cacheMode = WebSettings.LOAD_NO_CACHE
            domStorageEnabled = false
            setSupportZoom(true)
            builtInZoomControls = false
            displayZoomControls = false
        }
        web.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(
                view: WebView?,
                request: WebResourceRequest?,
            ): Boolean {
                val uri = request?.url ?: return true
                // 仅放行 file:///android_asset/；其它（含 http/mailto）一律拦截。
                return uri.scheme != "file"
            }
        }
    }

    private fun acceptAndContinue() {
        PrivacyPolicyConsentPrefs.saveAccepted(this)
        openMainAndFinish()
    }

    private fun openMainAndFinish() {
        val next = Intent(this, MainActivity::class.java).apply {
            // 透传冷启动/推送带来的 data，便于 Main 侧 capture。
            data = intent?.data
            action = intent?.action
            intent?.extras?.let { putExtras(it) }
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        startActivity(next)
        finish()
    }

    private fun declineAndExit() {
        // 不写同意；结束任务并杀进程，避免残留。
        finishAffinity()
        Process.killProcess(Process.myPid())
    }
}
