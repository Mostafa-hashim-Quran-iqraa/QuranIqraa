package com.iqraa.quran.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import android.os.Bundle
import android.util.Size
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.RemoteViews
import com.iqraa.quran.MainActivity
import com.iqraa.quran.R
import java.io.ByteArrayOutputStream
import kotlin.math.min
import kotlin.math.sqrt

class PlayerWidget : HomeWidget(WidgetKind.PLAYER)

class AyahWidget : HomeWidget(WidgetKind.AYAH)

class ReadingWidget : HomeWidget(WidgetKind.READING)

abstract class HomeWidget(private val kind: WidgetKind) : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = AyahWork.refresh(context)

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) =
        HomeWidgets.draw(context, kind)
}

private class Look(
    val background: Int,
    val button: Int,
    val main: Int,
    val title: Int,
    val subtitle: Int,
    val icon: Int,
    val mainIcon: Int,
)

private const val WHITE = 0xFFFFFFFF.toInt()
private const val GREEN = 0xFF0B6B50.toInt()
private const val DEEP = 0xFF07382B.toInt()
private const val INK = 0xFF14211C.toInt()

private val WidgetStyle.look
    get() = when (this) {
        WidgetStyle.GREEN -> Look(
            R.drawable.widget_green, R.drawable.widget_button_green, R.drawable.widget_main_green,
            WHITE, 0xFFB9D9CD.toInt(), 0xFFE5C988.toInt(), DEEP,
        )
        WidgetStyle.LIGHT -> Look(
            R.drawable.widget_light, R.drawable.widget_button_light, R.drawable.widget_main_light,
            INK, 0xFF5C6B64.toInt(), GREEN, WHITE,
        )
        WidgetStyle.CLEAR -> Look(
            R.drawable.widget_clear, R.drawable.widget_button_clear, R.drawable.widget_main_clear,
            WHITE, 0xFFEEF3F0.toInt(), WHITE, DEEP,
        )
    }

/** Draws the widgets of the home screen from [WidgetState]. */
object HomeWidgets {
    private fun provider(kind: WidgetKind) = when (kind) {
        WidgetKind.PLAYER -> PlayerWidget::class.java
        WidgetKind.AYAH -> AyahWidget::class.java
        WidgetKind.READING -> ReadingWidget::class.java
    }

    fun component(context: Context, kind: WidgetKind) = ComponentName(context, provider(kind))

    private fun ids(context: Context, kind: WidgetKind): IntArray =
        AppWidgetManager.getInstance(context)?.getAppWidgetIds(component(context, kind)) ?: intArrayOf()

    fun any(context: Context, kind: WidgetKind) = ids(context, kind).isNotEmpty()

    fun draw(context: Context) = WidgetKind.entries.forEach { draw(context, it) }

    fun draw(context: Context, kind: WidgetKind) {
        val ids = ids(context, kind)
        if (ids.isEmpty()) return
        val manager = AppWidgetManager.getInstance(context)
        val state = WidgetStore.of(context).read()
        for (id in ids) {
            val (portrait, landscape) = sizes(kind, manager.getAppWidgetOptions(id))
            val upright = views(context, state, kind, state.style(kind), portrait)
            manager.updateAppWidget(
                id,
                if (landscape == portrait) upright
                else RemoteViews(views(context, state, kind, state.style(kind), landscape), upright),
            )
        }
    }

    /** In dp, upright and lying. Some home screens tell nothing until the widget is resized. */
    private fun sizes(kind: WidgetKind, options: Bundle): Pair<Size, Size> {
        fun of(width: String, height: String): Size? {
            val w = options.getInt(width)
            val h = options.getInt(height)
            return if (w > 0 && h > 0) Size(w, h) else null
        }
        val first = if (kind == WidgetKind.READING) Size(160, 140) else Size(320, 140)
        val upright = of(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
        val lying = of(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
        return (upright ?: first) to (lying ?: upright ?: first)
    }

    fun canAdd(context: Context): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            AppWidgetManager.getInstance(context)?.isRequestPinAppWidgetSupported == true

    /** The home screen asks the reader. */
    fun add(context: Context, kind: WidgetKind): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && canAdd(context) &&
            AppWidgetManager.getInstance(context).requestPinAppWidget(component(context, kind), shown(context, kind), null)

    /** What the home screen shows while it asks. */
    private fun shown(context: Context, kind: WidgetKind) = WidgetStore.of(context).read().let { state ->
        Bundle().apply {
            putParcelable(
                AppWidgetManager.EXTRA_APPWIDGET_PREVIEW,
                views(context, state, kind, state.style(kind), previewSize(kind)),
            )
        }
    }

    private fun previewSize(kind: WidgetKind) = if (kind == WidgetKind.READING) Size(160, 140) else Size(320, 150)

    /** A PNG of the widget with what it shows now. */
    fun preview(context: Context, kind: WidgetKind, style: WidgetStyle): ByteArray {
        val size = previewSize(kind)
        val view = views(context, WidgetStore.of(context).read(), kind, style, size).apply(context, FrameLayout(context))
        val density = context.resources.displayMetrics.density
        val width = (size.width * density).toInt()
        val height = (size.height * density).toInt()
        view.measure(
            View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY),
        )
        view.layout(0, 0, width, height)
        val picture = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(picture))
        return ByteArrayOutputStream().also { picture.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
    }

    /** [size] in dp. The app's own page shows the same views. */
    fun views(context: Context, state: WidgetState, kind: WidgetKind, style: WidgetStyle, size: Size): RemoteViews {
        val draw = Drawing(context, state, style.look, size)
        return when (kind) {
            WidgetKind.PLAYER -> state.player?.let { draw.player(it) }
            WidgetKind.READING -> state.reading?.let { draw.reading(it) }
            WidgetKind.AYAH -> Ayahs.of(context).find(state.widgetAyah ?: state.ayah)?.let { draw.ayah(it) }
        }.takeIf { state.ready } ?: draw.first()
    }
}

private class Drawing(
    private val context: Context,
    private val state: WidgetState,
    private val look: Look,
    private val size: Size,
) {
    private val texts = WidgetTexts(state.language)

    private fun layout(id: Int) = RemoteViews(context.packageName, id).apply {
        setInt(R.id.widget_root, "setBackgroundResource", look.background)
        // The app's language, which may not be the phone's.
        setInt(R.id.widget_root, "setLayoutDirection", if (texts.arabic) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
    }

    private fun RemoteViews.text(id: Int, text: String, color: Int) {
        setTextViewText(id, text)
        setTextColor(id, color)
    }

    private fun RemoteViews.button(id: Int, label: String, press: PendingIntent?, icon: Int? = null, main: Boolean = false) {
        setInt(id, "setBackgroundResource", if (main) look.main else look.button)
        if (icon != null) setImageViewResource(id, icon)
        setInt(id, "setColorFilter", if (main) look.mainIcon else look.icon)
        setContentDescription(id, label)
        if (press != null) setOnClickPendingIntent(id, press)
    }

    fun first() = layout(R.layout.widget_first).apply {
        button(R.id.widget_book, texts.openFirst, null)
        text(R.id.widget_title, texts.openFirst, look.title)
        setOnClickPendingIntent(R.id.widget_root, open(Tap.FIRST, "first"))
    }

    /** Smaller, it loses the search, then the names, then the ayah. The buttons stay. */
    fun player(player: PlayerState) = when {
        size.height < 76 -> layout(R.layout.widget_player_row).apply {
            if (size.width < 230) hide(R.id.widget_texts) else names(player)
            if (size.height < 48) hide(R.id.widget_subtitle)
        }
        size.height < 125 || size.width < 172 -> layout(R.layout.widget_player_small).apply {
            ayah(player.text, size.height - 10 - 34, 20f, min = 10f, maxLines = 3, side = 8)
        }
        else -> layout(R.layout.widget_player).apply {
            names(player)
            // Between the row above and the buttons.
            ayah(player.text, size.height - 26 - 33 - 42, 24f, min = 13f, maxLines = 3)
            if (size.width < 200) hide(R.id.widget_search)
            else button(R.id.widget_search, texts.search, open(Tap.SEARCH, "search"))
        }
    }.apply {
        if (size.width < 144) hide(R.id.widget_previous)
        fun press(tap: Tap, kind: String) = if (player.canPlay) send(tap, kind) else open(Tap.PLAY_IN_APP, "play")
        button(
            R.id.widget_play,
            if (player.playing) texts.pause else texts.play,
            press(Tap.TOGGLE, "toggle"),
            if (player.playing) R.drawable.widget_pause else R.drawable.widget_play,
            main = true,
        )
        button(R.id.widget_next, texts.next, press(Tap.NEXT, "next"))
        button(R.id.widget_previous, texts.previous, press(Tap.PREVIOUS, "previous"))
        setOnClickPendingIntent(R.id.widget_root, open(Tap.PLAYER_AYAH, "ayah", ref = player.ref))
    }

    private fun RemoteViews.hide(id: Int) = setViewVisibility(id, View.GONE)

    private fun RemoteViews.names(player: PlayerState) {
        text(R.id.widget_title, texts.surahAyah(player.ar, player.en, player.ref), look.title)
        text(R.id.widget_subtitle, texts.name(player.reciterAr, player.reciterEn), look.subtitle)
    }

    /** Smaller, it loses its place, then the buttons. */
    fun ayah(ayah: AyahText) = layout(R.layout.widget_ayah).apply {
        text(R.id.widget_title, texts.ayahPlace(ayah.ar, ayah.en, ayah.ref), look.subtitle)
        if (size.height < 100 || size.width < 130) {
            hide(R.id.widget_foot)
            inset(8)
            ayah(ayah.text, size.height - 16, 22f, min = 10f, side = 8)
        } else {
            if (size.width < 190) setViewVisibility(R.id.widget_title, View.INVISIBLE)
            ayah(ayah.text, size.height - 26 - 33, 26f, min = if (size.width < 220) 12f else null)
        }
        val plays = state.player?.canPlay != false
        button(
            R.id.widget_listen,
            texts.listen,
            if (plays) send(Tap.LISTEN, "listen", ayah.ref) else open(Tap.LISTEN_IN_APP, "play", ref = ayah.ref),
        )
        button(R.id.widget_another, texts.another, send(Tap.ANOTHER, "another"))
        setOnClickPendingIntent(R.id.widget_root, open(Tap.AYAH, "ayah", ref = ayah.ref))
    }

    /** Smaller, it loses the book, then its first line, then the page. */
    fun reading(reading: ReadingState) = layout(R.layout.widget_reading).apply {
        if (size.height < 112) {
            hide(R.id.widget_book)
            hide(R.id.widget_space)
            setInt(R.id.widget_root, "setGravity", Gravity.CENTER)
            inset(8)
        }
        if (size.height < 76) hide(R.id.widget_subtitle)
        if (size.height < 58) hide(R.id.widget_place)
        button(R.id.widget_book, texts.continueReading, null)
        text(R.id.widget_subtitle, texts.continueReading, look.subtitle)
        text(R.id.widget_title, texts.surah(reading.ar, reading.en), look.title)
        text(R.id.widget_place, texts.reading(reading), look.subtitle)
        setOnClickPendingIntent(R.id.widget_root, open(Tap.READING, "page", page = reading.page))
    }

    /** In dp, on every side. */
    private fun RemoteViews.inset(side: Int) = (side * context.resources.displayMetrics.density).toInt().let {
        setViewPadding(R.id.widget_root, it, it, it, it)
    }

    /** [height], [side] and the letters' sizes in dp. With a [min] a long ayah may end in "…". */
    private fun RemoteViews.ayah(
        text: String,
        height: Int,
        letters: Float,
        min: Float? = null,
        maxLines: Int = Int.MAX_VALUE,
        side: Int = 15,
    ) {
        if (height < 20) return setViewVisibility(R.id.widget_ayah, View.INVISIBLE)
        val metrics = context.resources.displayMetrics
        val width = (size.width - 2 * side).coerceAtLeast(40)
        // The system takes one screen and a half of pixels from a widget, for both directions together.
        val most = metrics.widthPixels.toFloat() * metrics.heightPixels * 0.5f
        val scale = min(metrics.density, sqrt(most / (width * height)))
        val painted = AyahPainter(context).paint(
            text,
            (width * scale).toInt(),
            (height * scale).toInt(),
            letters * scale * (height / 60f).coerceIn(1f, 1.8f),
            look.title,
            min = min?.times(scale),
            maxLines = maxLines,
        )
        setImageViewBitmap(R.id.widget_ayah, painted.bitmap)
        setContentDescription(R.id.widget_ayah, text)
    }

    /** What tells one button's intent from another's. */
    private enum class Tap {
        FIRST, SEARCH, PLAY_IN_APP, PLAYER_AYAH, LISTEN_IN_APP, AYAH, READING, TOGGLE, NEXT, PREVIOUS, LISTEN, ANOTHER,
    }

    private val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

    private fun open(tap: Tap, kind: String, ref: String? = null, page: Int = 0): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .setAction(WidgetBridge.OPEN)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra("kind", kind)
            .putExtra("ref", ref)
            .putExtra("page", page)
        return PendingIntent.getActivity(context, tap.ordinal, intent, flags)
    }

    private fun send(tap: Tap, kind: String, ref: String? = null): PendingIntent {
        val intent = Intent(context, WidgetActions::class.java)
            // At once, and not after what else the phone has to tell.
            .addFlags(Intent.FLAG_RECEIVER_FOREGROUND)
            .putExtra("kind", kind)
            .putExtra("ref", ref)
        return PendingIntent.getBroadcast(context, tap.ordinal, intent, flags)
    }
}
