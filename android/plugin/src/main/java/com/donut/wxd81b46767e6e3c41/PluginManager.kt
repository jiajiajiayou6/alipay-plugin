package com.donut.wxd81b46767e6e3c41

import android.app.Activity
import android.os.Handler
import android.os.Looper
import com.alipay.sdk.app.PayTask
import com.tencent.luggage.wxa.SaaA.plugin.NativePluginInterface
import com.tencent.luggage.wxa.SaaA.plugin.AsyncJsApi
import com.tencent.luggage.wxa.SaaA.plugin.NativePluginBase
import org.json.JSONObject

/**
 * 支付宝 APP 支付插件（Android）@20261204
 * 前端调用：wx.miniapp.loadNativePlugin({pluginId}) -> plugin.aliPay({orderInfo}, callback)
 * 原理：服务端下单返回 orderInfo -> 本插件用支付宝 SDK 的 PayTask.payV2 拉起支付宝 App
 * 注意：payV2 必须在【子线程】调用，结果通过 callback 异步回传 JS
 */
class PluginManager : NativePluginBase(), NativePluginInterface {

    private val TAG = "AliPayPlugin"

    override fun getPluginID(): String = BuildConfig.PLUGIN_ID

    /**
     * 暴露给 JS 的异步方法：aliPay({orderInfo}, callback)
     * @param data JS 传入的对象，含 orderInfo 字符串（服务端签名生成）
     * @param callback 支付结果回调，回传 Map：resultStatus/result/memo
     * @param activity 当前小程序运行时 Activity（框架注入）
     */
    @AsyncJsApi(methodName = "aliPay")
    fun aliPay(data: JSONObject?, callback: (data: Any) -> Unit, activity: Activity) {
        val orderInfo = data?.optString("orderInfo") ?: ""
        android.util.Log.i(TAG, "aliPay called, orderInfo len=${orderInfo.length}")
        if (orderInfo.isEmpty()) {
            callback(mapOf("resultStatus" to "4000", "memo" to "orderInfo为空"))
            return
        }
        // 支付必须在子线程执行
        Thread {
            try {
                val payTask = PayTask(activity)
                // 第二个参数 true：调起支付宝前显示 loading 过渡
                val result: Map<String, String> = payTask.payV2(orderInfo, true)
                android.util.Log.i(TAG, "payV2 result=$result")
                // 回调切回主线程
                Handler(Looper.getMainLooper()).post {
                    callback(result)
                }
            } catch (e: Throwable) {
                android.util.Log.e(TAG, "payV2 exception", e)
                Handler(Looper.getMainLooper()).post {
                    callback(mapOf("resultStatus" to "4000", "memo" to ("调用支付宝异常:" + e.message)))
                }
            }
        }.start()
    }
}
