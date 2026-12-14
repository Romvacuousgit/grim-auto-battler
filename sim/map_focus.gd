class_name MapFocus
extends RefCounted
## Scroll target that centres the current node and the reachable steps beyond it.


static func scroll_y(points: Array, view_h: float, content_h: float) -> int:
	if points.is_empty() or view_h <= 1.0:
		return 0
	var lo := float(points[0])
	var hi := float(points[0])
	for value in points:
		lo = minf(lo, float(value))
		hi = maxf(hi, float(value))
	var mid := (lo + hi) * 0.5
	var max_scroll := maxi(0, int(ceil(content_h - view_h)))
	return clampi(int(round(mid - view_h * 0.5)), 0, max_scroll)
