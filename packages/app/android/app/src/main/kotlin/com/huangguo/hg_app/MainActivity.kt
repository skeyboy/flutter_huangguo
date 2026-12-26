package com.huangguo.hg_app

import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

private const val PIP_CHANNEL = "hg_pip"
private const val PIP_ACTION_BROADCAST = "com.huangguo.hg_app.PIP_CONTROL"
private const val PIP_EXTRA_CONTROL = "pip_control"
private const val PIP_CONTROL_PAUSE = "pause"
private const val PIP_CONTROL_PLAY = "play"
private const val PIP_CONTROL_RETURN = "return"
private const val PIP_CONTROL_CLOSE = "close"

/// 画中画悬浮窗按钮的静态广播接收器。
/// PiP 窗口中的 Activity 默认无输入焦点，系统通过 RemoteAction 的 PendingIntent 派发点击事件。
class PipControlReceiver : BroadcastReceiver() {
    companion object {
        var onControl: ((String) -> Unit)? = null
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != PIP_ACTION_BROADCAST) return
        val control = intent.getStringExtra(PIP_EXTRA_CONTROL) ?: return
        onControl?.invoke(control)
    }
}

class MainActivity : FlutterActivity() {
    companion object {
        const val EXTRA_OPEN_ALICE = "open_alice"
        private const val ALICE_OVERLAY_CHANNEL = "hg_alice_overlay"
    }

    private var pipChannel: MethodChannel? = null
    private var aliceOverlayChannel: MethodChannel? = null
    private var dartReady = false
    private var pendingAliceOpen = false

    /// 是否允许自动进入 PiP（设置开关 && 正在播放 && 设备支持）。
    private var pipAllowed = false
    private var pipPlaying = true
    private var pipAspectNumerator = 9
    private var pipAspectDenominator = 16

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PIP_CHANNEL,
        )
        pipChannel = channel
        PipControlReceiver.onControl = ::handlePipControl
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> result.success(canUsePip())
                "isInPip" -> result.success(isInPictureInPictureMode)
                "setPipEnabled" -> {
                    val args = call.arguments as? Map<*, *>
                    pipAllowed = (args?.get("enabled") as? Boolean) == true && canUsePip()
                    pipPlaying = (args?.get("playing") as? Boolean) != false
                    val w = (args?.get("aspectWidth") as? Number)?.toInt() ?: 9
                    val h = (args?.get("aspectHeight") as? Number)?.toInt() ?: 16
                    if (w > 0 && h > 0) {
                        pipAspectNumerator = w
                        pipAspectDenominator = h
                    }
                    syncPipParams()
                    result.success(canUsePip())
                }
                "enterPip" -> result.success(enterPip())
                "exitPip" -> {
                    bringAppToFront()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // Alice 全局调试悬浮球：权限查询、启动/隐藏与请求计数同步
        pendingAliceOpen = intent?.getBooleanExtra(EXTRA_OPEN_ALICE, false) == true
        intent?.removeExtra(EXTRA_OPEN_ALICE)
        val overlayChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ALICE_OVERLAY_CHANNEL,
        )
        aliceOverlayChannel = overlayChannel
        overlayChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "markReady" -> {
                    dartReady = true
                    result.success(null)
                    flushPendingAliceOpen()
                }
                "hasPermission" ->
                    result.success(AliceOverlayService.canDrawOverlays(this))
                "requestPermission" -> {
                    requestOverlayPermission()
                    result.success(null)
                }
                "showOverlay" -> {
                    if (AliceOverlayService.canDrawOverlays(this)) {
                        val count = (call.arguments as? Number)?.toInt() ?: 0
                        AliceOverlayService.show(this, count)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "hideOverlay" -> {
                    AliceOverlayService.hide(this)
                    result.success(null)
                }
                "updateCount" -> {
                    val count = (call.arguments as? Number)?.toInt() ?: 0
                    AliceOverlayService.updateCount(this, count)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra(EXTRA_OPEN_ALICE, false)) {
            intent.removeExtra(EXTRA_OPEN_ALICE)
            if (dartReady) {
                aliceOverlayChannel?.invokeMethod("onOverlayTap", null)
            } else {
                pendingAliceOpen = true
            }
        }
    }

    private fun flushPendingAliceOpen() {
        if (!pendingAliceOpen || !dartReady) return
        pendingAliceOpen = false
        aliceOverlayChannel?.invokeMethod("onOverlayTap", null)
    }

    private fun requestOverlayPermission() {
        if (AliceOverlayService.canDrawOverlays(this)) return
        try {
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName"),
                ),
            )
        } catch (_: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION))
            } catch (_: Exception) {
                // 个别 ROM 无此设置页时忽略，用户可手动在系统设置授权
            }
        }
    }

    override fun onDestroy() {
        PipControlReceiver.onControl = null
        pipChannel?.setMethodCallHandler(null)
        pipChannel = null
        aliceOverlayChannel?.setMethodCallHandler(null)
        aliceOverlayChannel = null
        dartReady = false
        super.onDestroy()
    }

    /// 用户按 Home / 切换应用时触发（Android 12 以下或按钮导航的主要自动进入时机）。
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (pipAllowed && !isInPictureInPictureMode) {
            enterPip()
        }
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration,
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        pipChannel?.invokeMethod("onPipModeChanged", isInPictureInPictureMode)
    }

    /// 真正离开应用（非 PiP）时通知 Dart 暂停播放，避免后台继续出声。
    override fun onStop() {
        super.onStop()
        if (!isInPictureInPictureMode) {
            pipChannel?.invokeMethod("onAppStopped", null)
        }
    }

    private fun canUsePip(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    private fun clampedAspect(): Rational {
        val ratio = pipAspectNumerator.toDouble() / pipAspectDenominator.toDouble()
        return when {
            ratio < 0.5 -> Rational(1, 2)
            ratio > 2.0 -> Rational(2, 1)
            else -> Rational(pipAspectNumerator, pipAspectDenominator)
        }
    }

    private fun buildPipParams(): PictureInPictureParams {
        val builder = PictureInPictureParams.Builder()
            .setAspectRatio(clampedAspect())
            .setActions(buildPipActions())
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setAutoEnterEnabled(pipAllowed)
        }
        return builder.build()
    }

    private fun buildPipActions(): List<RemoteAction> {
        val playPauseIcon = if (pipPlaying) R.drawable.ic_pip_pause else R.drawable.ic_pip_play
        val playPauseLabel = getString(if (pipPlaying) R.string.pip_pause else R.string.pip_play)
        val returnLabel = getString(R.string.pip_return)
        val closeLabel = getString(R.string.pip_close)
        val actions = listOf(
            RemoteAction(
                Icon.createWithResource(this, playPauseIcon),
                playPauseLabel,
                playPauseLabel,
                controlPendingIntent(if (pipPlaying) PIP_CONTROL_PAUSE else PIP_CONTROL_PLAY),
            ),
            RemoteAction(
                Icon.createWithResource(this, R.drawable.ic_pip_return),
                returnLabel,
                returnLabel,
                controlPendingIntent(PIP_CONTROL_RETURN),
            ),
            RemoteAction(
                Icon.createWithResource(this, R.drawable.ic_pip_close),
                closeLabel,
                closeLabel,
                controlPendingIntent(PIP_CONTROL_CLOSE),
            ),
        )
        val max = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getMaxNumPictureInPictureActions()
        } else {
            actions.size
        }
        return actions.take(max.coerceAtLeast(1))
    }

    private fun controlPendingIntent(control: String): PendingIntent {
        val intent = Intent(this, PipControlReceiver::class.java).apply {
            action = PIP_ACTION_BROADCAST
            putExtra(PIP_EXTRA_CONTROL, control)
        }
        return PendingIntent.getBroadcast(
            this,
            control.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun syncPipParams() {
        if (!canUsePip()) return
        try {
            setPictureInPictureParams(buildPipParams())
        } catch (_: Exception) {
            // 部分 ROM 在 Activity 未就绪时会拒绝更新参数，忽略即可
        }
    }

    private fun enterPip(): Boolean {
        if (!canUsePip() || isInPictureInPictureMode) return false
        return try {
            enterPictureInPictureMode(buildPipParams())
            true
        } catch (_: Exception) {
            false
        }
    }

    /// 将本应用的任务栈切回前台，系统随之退出 PiP，视频播放不中断。
    private fun bringAppToFront() {
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
        }
        startActivity(intent)
    }

    private fun handlePipControl(control: String) {
        if (control == PIP_CONTROL_RETURN) bringAppToFront()
        pipChannel?.invokeMethod("onPipAction", control)
    }
}
