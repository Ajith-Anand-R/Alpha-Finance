package com.alphafinance.app.ui.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.theme.ChartPalette
import com.alphafinance.app.ui.theme.ExpenseCoral
import com.alphafinance.app.ui.theme.IncomeTeal
import com.alphafinance.core.common.Money
import java.time.LocalDate
import kotlin.math.max

/**
 * Interactive-feeling animated Donut chart for category spending breakdown.
 */
@Composable
fun CategoryDonutChart(
    data: Map<String, Money>,
    masked: Boolean,
    modifier: Modifier = Modifier
) {
    val entries = data.entries.toList()
    val total = entries.sumOf { it.value.paise }.coerceAtLeast(1L)
    val sweepAnim by animateFloatAsState(
        targetValue = 1f,
        animationSpec = tween(durationMillis = 700),
        label = "donut_sweep"
    )

    if (entries.isEmpty()) {
        Box(
            modifier = modifier
                .fillMaxWidth()
                .height(140.dp),
            contentAlignment = Alignment.Center
        ) {
            Text(
                "No expense breakdown yet",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
        return
    }

    Row(
        modifier = modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        Box(contentAlignment = Alignment.Center, modifier = Modifier.size(144.dp)) {
            Canvas(modifier = Modifier.size(136.dp)) {
                val strokeWidth = 22.dp.toPx()
                val pad = strokeWidth / 2f
                var startAngle = -90f
                entries.take(7).forEachIndexed { idx, e ->
                    val fraction = e.value.paise.toFloat() / total.toFloat()
                    val sweep = (fraction * 360f * sweepAnim) - 2f
                    if (sweep > 0.5f) {
                        drawArc(
                            color = ChartPalette[idx % ChartPalette.size],
                            startAngle = startAngle,
                            sweepAngle = sweep,
                            useCenter = false,
                            topLeft = Offset(pad, pad),
                            size = Size(size.width - strokeWidth, size.height - strokeWidth),
                            style = Stroke(width = strokeWidth, cap = StrokeCap.Round)
                        )
                    }
                    startAngle += fraction * 360f
                }
            }
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    "TOTAL",
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Text(
                    Money(total).formatCompact(masked = masked),
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold
                )
            }
        }

        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            entries.take(6).forEachIndexed { idx, (label, amount) ->
                val pct = ((amount.paise.toDouble() / total.toDouble()) * 100).toInt()
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .size(9.dp)
                            .clip(CircleShape)
                            .background(ChartPalette[idx % ChartPalette.size])
                    )
                    Spacer(Modifier.width(6.dp))
                    Text(
                        label,
                        modifier = Modifier.weight(1f),
                        style = MaterialTheme.typography.bodyMedium,
                        maxLines = 1
                    )
                    Text(
                        if (masked) "•••" else "$pct%",
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
    }
}

data class MonthlyBarPoint(
    val label: String,
    val income: Money,
    val expense: Money
)

/**
 * Grouped bar chart comparing monthly Income vs Expenses with Indian labels.
 */
@Composable
fun IncomeExpenseBarChart(
    points: List<MonthlyBarPoint>,
    masked: Boolean,
    modifier: Modifier = Modifier
) {
    val maxVal = max(
        1L,
        points.maxOfOrNull { max(it.income.paise, it.expense.paise) } ?: 1L
    )
    val anim by animateFloatAsState(1f, tween(650), label = "bar_anim")
    val gridColor = MaterialTheme.colorScheme.outline.copy(alpha = 0.45f)

    Column(modifier = modifier.fillMaxWidth()) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            LegendDot(IncomeTeal, "Income")
            LegendDot(ExpenseCoral, "Expenses")
        }
        Spacer(Modifier.height(10.dp))
        Canvas(
            modifier = Modifier
                .fillMaxWidth()
                .height(160.dp)
        ) {
            val h = size.height
            val w = size.width
            // Horizontal guide lines
            repeat(3) { i ->
                val y = h * (i / 3f)
                drawLine(gridColor, Offset(0f, y), Offset(w, y), strokeWidth = 1.dp.toPx())
            }
            if (points.isEmpty()) return@Canvas
            val groupW = w / points.size.toFloat()
            val barW = (groupW * 0.28f).coerceAtMost(20.dp.toPx())
            val gap = 4.dp.toPx()

            points.forEachIndexed { idx, p ->
                val cx = groupW * idx + groupW / 2f
                val incH = (p.income.paise.toFloat() / maxVal.toFloat()) * (h - 8.dp.toPx()) * anim
                val expH = (p.expense.paise.toFloat() / maxVal.toFloat()) * (h - 8.dp.toPx()) * anim

                drawRoundRect(
                    color = IncomeTeal,
                    topLeft = Offset(cx - barW - gap / 2f, h - incH),
                    size = Size(barW, incH.coerceAtLeast(2f)),
                    cornerRadius = CornerRadius(4.dp.toPx(), 4.dp.toPx())
                )
                drawRoundRect(
                    color = ExpenseCoral,
                    topLeft = Offset(cx + gap / 2f, h - expH),
                    size = Size(barW, expH.coerceAtLeast(2f)),
                    cornerRadius = CornerRadius(4.dp.toPx(), 4.dp.toPx())
                )
            }
        }
        Spacer(Modifier.height(6.dp))
        Row(modifier = Modifier.fillMaxWidth()) {
            points.forEach { p ->
                Column(
                    modifier = Modifier.weight(1f),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text(p.label, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    if (!masked && p.expense.isPositive) {
                        Text(p.expense.formatCompact(), style = MaterialTheme.typography.labelMedium, maxLines = 1)
                    }
                }
            }
        }
    }
}

/**
 * Trend sparkline showing cumulative net savings or daily spend trajectory.
 */
@Composable
fun TrendLineChart(
    values: List<Float>,
    lineColor: Color,
    modifier: Modifier = Modifier
) {
    if (values.size < 2) return
    val minV = values.minOrNull() ?: 0f
    val maxV = values.maxOrNull() ?: 1f
    val span = (maxV - minV).takeIf { it > 0f } ?: 1f

    Canvas(
        modifier = modifier
            .fillMaxWidth()
            .height(92.dp)
    ) {
        val path = Path()
        val stepX = size.width / (values.size - 1).toFloat()
        values.forEachIndexed { idx, v ->
            val x = idx * stepX
            val y = size.height - ((v - minV) / span) * (size.height - 12.dp.toPx()) - 6.dp.toPx()
            if (idx == 0) path.moveTo(x, y) else path.lineTo(x, y)
        }
        drawPath(
            path = path,
            color = lineColor,
            style = Stroke(width = 3.dp.toPx(), cap = StrokeCap.Round)
        )
        // Endpoint dot
        val lastX = size.width
        val lastY = size.height - ((values.last() - minV) / span) * (size.height - 12.dp.toPx()) - 6.dp.toPx()
        drawCircle(color = lineColor, radius = 5.dp.toPx(), center = Offset(lastX, lastY))
    }
}

/**
 * Spending Heatmap calendar grid (last 28 days) showing daily spending intensity.
 */
@Composable
fun SpendingHeatmap(
    dailyTotals: Map<LocalDate, Money>,
    referenceDate: LocalDate = LocalDate.now(),
    modifier: Modifier = Modifier
) {
    val days = (27 downTo 0).map { referenceDate.minusDays(it.toLong()) }
    val maxPaise = max(1L, days.maxOfOrNull { dailyTotals[it]?.paise ?: 0L } ?: 1L)
    val baseColor = MaterialTheme.colorScheme.primary
    val emptyColor = MaterialTheme.colorScheme.surfaceVariant

    Column(modifier = modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(6.dp)) {
        days.chunked(7).forEach { week ->
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                week.forEach { d ->
                    val spent = dailyTotals[d]?.paise ?: 0L
                    val intensity = if (spent == 0L) 0f else (spent.toFloat() / maxPaise.toFloat()).coerceIn(0.18f, 1f)
                    val bg = if (spent == 0L) emptyColor else baseColor.copy(alpha = intensity)
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .aspectRatio(1.25f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(bg),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            d.dayOfMonth.toString(),
                            style = MaterialTheme.typography.labelMedium,
                            color = if (intensity > 0.55f) Color.White else MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }
        }
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.End,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text("Less", style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Spacer(Modifier.width(4.dp))
            listOf(0f, 0.25f, 0.55f, 0.8f, 1f).forEach { a ->
                Box(
                    modifier = Modifier
                        .size(10.dp)
                        .padding(1.dp)
                        .clip(RoundedCornerShape(2.dp))
                        .background(if (a == 0f) emptyColor else baseColor.copy(alpha = a))
                )
            }
            Spacer(Modifier.width(4.dp))
            Text("More", style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

@Composable
private fun LegendDot(color: Color, label: String) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Box(
            modifier = Modifier
                .size(8.dp)
                .clip(CircleShape)
                .background(color)
        )
        Spacer(Modifier.width(5.dp))
        Text(label, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}
