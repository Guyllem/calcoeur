package personalization

import kotlin.math.sqrt
import kotlin.test.Test
import kotlin.test.assertEquals

class EnclosingCircleTest {
    @Test
    fun `entoure un rectangle par ses coins`() {
        assertCircle(50.0, 30.0, sqrt(50.0 * 50 + 30 * 30), listOf(0.0 to 0.0, 100.0 to 0.0, 0.0 to 60.0, 100.0 to 60.0, 40.0 to 20.0))
    }

    @Test
    fun `s'appuie sur le plus grand cote d'un triangle aplati`() {
        assertCircle(100.0, 0.0, 100.0, listOf(0.0 to 0.0, 200.0 to 0.0, 90.0 to 30.0))
    }

    @Test
    fun `passe par les trois sommets d'un triangle pointu`() {
        assertCircle(0.0, 0.0, 100.0, listOf(0.0 to 100.0, 86.6025 to -50.0, -86.6025 to -50.0))
    }

    private fun assertCircle(x: Double, y: Double, radius: Double, points: List<Pair<Double, Double>>) {
        val circle = enclosingCircle(points.map { Point(it.first, it.second) })

        assertEquals(x, circle.center.x, 0.5)
        assertEquals(y, circle.center.y, 0.5)
        assertEquals(radius, circle.radius, 0.5)
    }
}
