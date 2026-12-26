package com.huangguo.hg_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.TextView
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * Alice 网络调试全局悬浮球。
 *
 * 使用 TYPE_APPLICATION_OVERLAY 常驻在桌面与所有应用之上：
 * - 可自由拖动并记住上次位置；
 * - 点击拉起 MainActivity，再由 Flutter 侧打开 Alice 请求列表；
 * - 点击请求数随 Dio 拦截到的请求数量实时更新。
 */
class AliceOverlayService : Service() {

    companion object {
        private const val ACTION_SHOW = "com.huangguo.hg_app.alice.overlay.SHOW"
        private const val ACTION_HIDE = "com.huangguo.hg_app.alice.overlay.HIDE"
        private const val ACTION_UPDATE_COUNT = "com.huangguo.hg_app.alice.overlay.UPDATE_COUNT"
        private const val EXTRA_COUNT = "count"
        private const val PREFS = "hg_alice_overlay"
        private const val KEY_X = "x"
        private const val KEY_Y = "y"
        private const val KEY_COUNT = "count"
        private const val NOTIFICATION_CHANNEL = "hg_alice_overlay"
        private const val NOTIFICATION_ID = 40507
        private const val BUBBLE_SIZE_DP = 48
        private const val BUBBLE_COLOR = 0xE605C46B.toInt()

        @Volatile
        private var instance: AliceOverlayService? = null

        /** 是否已授予「显示在其他应用上层」权限。 */
        fun canDrawOverlays(context: Context): Boolean =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)

        /** 启动并显示全局悬浮球；无权限时不启动。 */
        fun show(context: Context, count: Int) {
            if (!canDrawOverlays(context)) return
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putInt(KEY_COUNT, count.coerceAtLeast(0))
                .apply()
            val intent = Intent(context, AliceOverlayService::class.java).apply {
                action = ACTION_SHOW
                putExtra(EXTRA_COUNT, count)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        /** 停止悬浮球服务并移除悬浮窗。 */
        fun hide(context: Context) {
            context.stopService(Intent(context, AliceOverlayService::class.java))
        }

        /** 更新悬浮球上的请求数；服务未运行时仅缓存，下次显示时带上。 */
        fun updateCount(context: Context, count: Int) {
            val safeCount = count.coerceAtLeast(0)
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putInt(KEY_COUNT, safeCount)
                .apply()
            instance?.applyCount(safeCount)
        }
    }

    private lateinit var windowManager: WindowManager
    private lateinit var prefs: SharedPreferences
    private var bubbleView: TextView? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var count = 0

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        count = prefs.getInt(KEY_COUNT, 0).coerceAtLeast(0)
        startForegroundCompat()
        attachBubble()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_HIDE) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (!canDrawOverlays(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        when (intent?.action) {
            ACTION_SHOW, ACTION_UPDATE_COUNT -> applyCount(
                intent.getIntExtra(EXTRA_COUNT, count),
            )
        }
        if (bubbleView == null) attachBubble()
        return START_STICKY
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        clampIntoBounds()
    }

    override fun onDestroy() {
        instance = null
        bubbleView?.let { view ->
            try {
                windowManager.removeView(view)
            } catch (_: Exception) {
                // 视图已随窗口移除
            }
        }
        bubbleView = null
        layoutParams = null
        super.onDestroy()
    }

    private fun startForegroundCompat() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL,
                "Alice 网络调试",
                NotificationManager.IMPORTANCE_MIN,
            ).apply {
                description = "保持 Alice 调试悬浮球在桌面上可用"
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }
        val contentIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIFICATION_CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_alice)
            .setContentTitle("Alice 网络调试运行中")
            .setContentText("可拖动悬浮球到任意位置，点击查看请求明细")
            .setContentIntent(contentIntent)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).roundToInt()

    /** 悬浮窗可活动的屏幕尺寸（含状态栏区域，与 FLAG_LAYOUT_IN_SCREEN 坐标一致）。 */
    private fun screenSize(): Pair<Int, Int> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = windowManager.currentWindowMetrics.bounds
            return bounds.width() to bounds.height()
        }
        @Suppress("DEPRECATION")
        val metrics = resources.displayMetrics
        return metrics.widthPixels to metrics.heightPixels
    }

    private fun attachBubble() {
        if (bubbleView != null) return
        val size = dp(BUBBLE_SIZE_DP)
        val bubble = TextView(this).apply {
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            typeface = Typeface.DEFAULT_BOLD
            includeFontPadding = false
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(BUBBLE_COLOR)
            }
        }
        applyCountTo(bubble)

        val screen = screenSize()
        val maxX = (screen.first - size).coerceAtLeast(0)
        val maxY = (screen.second - size).coerceAtLeast(0)
        val savedX = prefs.getInt(KEY_X, -1)
        val savedY = prefs.getInt(KEY_Y, -1)
        val startX = if (savedX >= 0) savedX.coerceIn(0, maxX) else (maxX - dp(12)).coerceAtLeast(0)
        val startY = if (savedY >= 0) savedY.coerceIn(0, maxY) else dp(120).coerceAtMost(maxY)
        val params = WindowManager.LayoutParams(
            size,
            size,
            overlayWindowType(),
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = startX
            y = startY
        }

        bubble.setOnTouchListener(object : View.OnTouchListener {
            private var downRawX = 0f
            private var downRawY = 0f
            private var dragStartX = 0
            private var dragStartY = 0
            private var dragging = false

            private val touchSlop = dp(4)

            override fun onTouch(v: View, event: MotionEvent): Boolean {
                when (event.actionMasked) {
                    MotionEvent.ACTION_DOWN -> {
                        downRawX = event.rawX
                        downRawY = event.rawY
                        dragStartX = params.x
                        dragStartY = params.y
                        dragging = false
                        v.alpha = 0.85f
                        return true
                    }

                    MotionEvent.ACTION_MOVE -> {
                        val dx = event.rawX - downRawX
                        val dy = event.rawY - downRawY
                        if (!dragging && (abs(dx) > touchSlop || abs(dy) > touchSlop)) {
                            dragging = true
                        }
                        if (dragging) {
                            val current = screenSize()
                            val maxXNow = (current.first - size).coerceAtLeast(0)
                            val maxYNow = (current.second - size).coerceAtLeast(0)
                            params.x = (dragStartX + dx).roundToInt().coerceIn(0, maxXNow)
                            params.y = (dragStartY + dy).roundToInt().coerceIn(0, maxYNow)
                            try {
                                windowManager.updateViewLayout(v, params)
                            } catch (_: Exception) {
                                // 窗口正在销毁时忽略
                            }
                        }
                        return true
                    }

                    MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                        v.alpha = 1f
                        if (dragging) {
                            prefs.edit()
                                .putInt(KEY_X, params.x)
                                .putInt(KEY_Y, params.y)
                                .apply()
                        } else if (event.actionMasked == MotionEvent.ACTION_UP) {
                            openAliceInspector()
                        }
                        return true
                    }
                }
                return false
            }
        })

        bubbleView = bubble
        layoutParams = params
        try {
            windowManager.addView(bubble, params)
        } catch (_: Exception) {
            bubbleView = null
            layoutParams = null
            stopSelf()
        }
    }

    private fun overlayWindowType(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

    private fun applyCount(value: Int) {
        count = value.coerceAtLeast(0)
        bubbleView?.let(::applyCountTo)
    }

    private fun applyCountTo(view: TextView) {
        view.text = if (count > 99) "99+" else count.toString()
    }

    private fun clampIntoBounds() {
        val view = bubbleView ?: return
        val params = layoutParams ?: return
        val size = if (view.width > 0) view.width else dp(BUBBLE_SIZE_DP)
        val screen = screenSize()
        val maxX = (screen.first - size).coerceAtLeast(0)
        val maxY = (screen.second - size).coerceAtLeast(0)
        val newX = params.x.coerceIn(0, maxX)
        val newY = params.y.coerceIn(0, maxY)
        if (newX != params.x || newY != params.y) {
            params.x = newX
            params.y = newY
            try {
                windowManager.updateViewLayout(view, params)
            } catch (_: Exception) {
                // 忽略窗口状态异常
            }
        }
    }

    /** 点击悬浮球：拉起主界面；若 App 已在前台则直接打开 Alice 请求列表。 */
    private fun openAliceInspector() {
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
            putExtra(MainActivity.EXTRA_OPEN_ALICE, true)
        }
        try {
            startActivity(intent)
        } catch (_: Exception) {
            // 后台启动受限时忽略，等用户手动回到 App
        }
    }
}
