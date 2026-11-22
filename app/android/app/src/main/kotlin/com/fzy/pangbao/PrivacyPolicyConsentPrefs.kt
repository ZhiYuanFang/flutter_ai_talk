package com.fzy.pangbao

import android.content.Context

/**
 * 与 Flutter [PrivacyPolicyConsentStore] / shared_preferences 对齐。
 *
 * 文件名：`FlutterSharedPreferences`
 * 键：`flutter.privacy_policy_consent_v1`（Dart 侧逻辑键 `privacy_policy_consent_v1`）
 */
object PrivacyPolicyConsentPrefs {
    private const val PREFS_NAME = "FlutterSharedPreferences"
    private const val KEY = "flutter.privacy_policy_consent_v1"

    /** 是否已持久化同意。 */
    fun isAccepted(context: Context): Boolean {
        val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY, false)
    }

    /** 仅「同意并继续」写入。 */
    fun saveAccepted(context: Context) {
        val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putBoolean(KEY, true).apply()
    }
}
