package com.example.bubbly

import android.app.*
import android.content.Intent
import android.graphics.*
import android.os.Build
import android.os.IBinder
import android.view.*
import androidx.core.app.NotificationCompat

class BubbleService : Service() {

    private lateinit var wm: WindowManager
    private lateinit var bubbleView: View
    private var params: WindowManager.LayoutParams? = null

    private var startX = 0
    private var startY = 0
    private var startRawX = 0f
    private var startRawY = 0f
    private var dragging = false

    companion object {
        const val CHANNEL_ID = "bubbly_svc"
        const val NOTIF_ID = 42
        @JvmStatic var isRunning = false
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        isRunning = true

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(CHANNEL_ID, "Bubbly", NotificationManager.IMPORTANCE_LOW)
            ch.setShowBadge(false)
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager).createNotificationChannel(ch)
        }

        val notif = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Bubbly is running")
            .setContentText("Tap the B bubble to create")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .build()
        startForeground(NOTIF_ID, notif)

        wm = getSystemService(WINDOW_SERVICE) as WindowManager

        val px = dpToPx(72)
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else
            @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE

        params = WindowManager.LayoutParams(
            px, px, type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.CENTER
        }

        bubbleView = BubbleView(this)
        bubbleView.setOnTouchListener { _, event ->
            val p = params ?: return@setOnTouchListener false
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    startX = p.x; startY = p.y
                    startRawX = event.rawX; startRawY = event.rawY
                    dragging = false
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - startRawX).toInt()
                    val dy = (event.rawY - startRawY).toInt()
                    if (!dragging && dx * dx + dy * dy > 100) dragging = true
                    if (dragging) {
                        p.x = startX + dx; p.y = startY + dy
                        wm.updateViewLayout(bubbleView, p)
                    }
                }
                MotionEvent.ACTION_UP -> {
                    if (!dragging) openCanvas()
                }
            }
            true
        }

        wm.addView(bubbleView, params)
    }

    private fun openCanvas() {
        if (CanvasActivity.isOpen) {
            CanvasActivity.sendToBackground()
        } else {
            startActivity(
                Intent(this, CanvasActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
                }
            )
        }
    }

    private fun dpToPx(dp: Int) = (dp * resources.displayMetrics.density).toInt()

    override fun onDestroy() {
        super.onDestroy()
        isRunning = false
        if (::bubbleView.isInitialized) runCatching { wm.removeView(bubbleView) }
    }
}

class BubbleView(context: android.content.Context) : View(context) {
    private val glowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(140, 38, 166, 154)
        maskFilter = BlurMaskFilter(22f, BlurMaskFilter.Blur.NORMAL)
    }
    private val circlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#00897B")
    }
    private val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        textAlign = Paint.Align.CENTER
        typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
    }

    init { setLayerType(LAYER_TYPE_SOFTWARE, null) }

    override fun onDraw(canvas: Canvas) {
        val cx = width / 2f
        val cy = height / 2f
        val r = minOf(cx, cy) * 0.88f
        textPaint.textSize = r * 0.82f
        canvas.drawCircle(cx, cy, r, glowPaint)
        canvas.drawCircle(cx, cy, r * 0.80f, circlePaint)
        val fm = textPaint.fontMetrics
        canvas.drawText("B", cx, cy - (fm.ascent + fm.descent) / 2f, textPaint)
    }
}
