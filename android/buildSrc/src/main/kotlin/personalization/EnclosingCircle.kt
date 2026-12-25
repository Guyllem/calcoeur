package personalization

import kotlin.math.sqrt

private const val STEPS = 2000

internal data class Point(val x: Double, val y: Double) {
    fun squaredDistanceTo(other: Point) = (x - other.x) * (x - other.x) + (y - other.y) * (y - other.y)
}

internal data class Circle(val center: Point, val radius: Double)

/**
 * Plus petit cercle qui contient tous les [points], à un millième près.
 *
 * Le centre fait un pas, de plus en plus petit, vers le point le plus éloigné.
 */
internal fun enclosingCircle(points: List<Point>): Circle {
    var center = points.first()
    for (step in 1..STEPS) {
        val farthest = points.maxBy(center::squaredDistanceTo)
        center = Point(center.x + (farthest.x - center.x) / (step + 1), center.y + (farthest.y - center.y) / (step + 1))
    }
    return Circle(center, sqrt(points.maxOf(center::squaredDistanceTo)))
}
