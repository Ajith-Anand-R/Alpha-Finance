package com.alphafinance.app.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import com.alphafinance.core.security.AppThemeMode

val EmeraldPrimary = Color(0xFF0E7C66)
val EmeraldBright = Color(0xFF34D399)
val EmeraldDeep = Color(0xFF0B3B35)
val GoldAccent = Color(0xFFD98A1F)
val GoldSoft = Color(0xFFF6C453)
val ExpenseCoral = Color(0xFFD94F4F)
val ExpenseCoralSoft = Color(0xFFFF8585)
val IncomeTeal = Color(0xFF0F9D7A)
val IndigoInfo = Color(0xFF3B6FD8)

val ChartPalette = listOf(
    Color(0xFF0E7C66),
    Color(0xFF3B6FD8),
    Color(0xFFD98A1F),
    Color(0xFF8B5CF6),
    Color(0xFFD94F4F),
    Color(0xFF0891B2),
    Color(0xFF65A30D),
    Color(0xFFDB2777)
)

private val LightColors = lightColorScheme(
    primary = EmeraldPrimary,
    onPrimary = Color.White,
    primaryContainer = Color(0xFFD2F0E8),
    onPrimaryContainer = Color(0xFF052922),
    secondary = GoldAccent,
    onSecondary = Color.White,
    secondaryContainer = Color(0xFFFCE8C5),
    onSecondaryContainer = Color(0xFF3B2400),
    tertiary = IndigoInfo,
    onTertiary = Color.White,
    background = Color(0xFFF4F7F6),
    onBackground = Color(0xFF10201E),
    surface = Color(0xFFFFFFFF),
    onSurface = Color(0xFF10201E),
    surfaceVariant = Color(0xFFE7EFEC),
    onSurfaceVariant = Color(0xFF475C58),
    outline = Color(0xFFC8D6D2),
    error = ExpenseCoral,
    onError = Color.White
)

private val DarkColors = darkColorScheme(
    primary = EmeraldBright,
    onPrimary = Color(0xFF03231D),
    primaryContainer = Color(0xFF0D4439),
    onPrimaryContainer = Color(0xFFBDF7E5),
    secondary = GoldSoft,
    onSecondary = Color(0xFF2D1B00),
    secondaryContainer = Color(0xFF473004),
    onSecondaryContainer = Color(0xFFFFDF9B),
    tertiary = Color(0xFF7CA7FF),
    onTertiary = Color(0xFF072154),
    background = Color(0xFF0A1211),
    onBackground = Color(0xFFE5F0ED),
    surface = Color(0xFF121D1B),
    onSurface = Color(0xFFE5F0ED),
    surfaceVariant = Color(0xFF1B2B28),
    onSurfaceVariant = Color(0xFF9EB5B0),
    outline = Color(0xFF2E433F),
    error = ExpenseCoralSoft,
    onError = Color(0xFF3D0A0A)
)

private val AlphaTypography = Typography(
    headlineLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Bold,
        fontSize = 30.sp,
        lineHeight = 36.sp,
        letterSpacing = (-0.5).sp,
        fontFeatureSettings = "tnum"
    ),
    headlineMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Bold,
        fontSize = 22.sp,
        lineHeight = 28.sp,
        fontFeatureSettings = "tnum"
    ),
    titleLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.SemiBold,
        fontSize = 18.sp,
        lineHeight = 24.sp
    ),
    titleMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.SemiBold,
        fontSize = 15.sp,
        lineHeight = 20.sp
    ),
    bodyLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 15.sp,
        lineHeight = 21.sp
    ),
    bodyMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 13.sp,
        lineHeight = 18.sp
    ),
    labelLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.SemiBold,
        fontSize = 13.sp,
        lineHeight = 18.sp,
        fontFeatureSettings = "tnum"
    ),
    labelMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 11.sp,
        lineHeight = 14.sp,
        fontFeatureSettings = "tnum"
    )
)

@Composable
fun AlphaFinanceTheme(
    themeMode: AppThemeMode = AppThemeMode.SYSTEM,
    content: @Composable () -> Unit
) {
    val dark = when (themeMode) {
        AppThemeMode.SYSTEM -> isSystemInDarkTheme()
        AppThemeMode.LIGHT -> false
        AppThemeMode.DARK -> true
    }
    MaterialTheme(
        colorScheme = if (dark) DarkColors else LightColors,
        typography = AlphaTypography,
        content = content
    )
}
