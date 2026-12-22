class_name WallMesh
extends RefCounted
## Desenha uma parede com buracos para portas e janelas.
##
## A parede é dividida em uma grade que acompanha as bordas dos buracos;
## só as células cheias ganham faces. As texturas repetem a cada metro.

enum { INNER, OUTER, EDGE }

const HALF := RoomLayout.WALL_THICKNESS / 2.0


## A parede vai de x = 0 até [param length], com o lado de dentro em +z.
static func build(length: float, height: float, holes: Array[Rect2]) -> ArrayMesh:
	var columns := _cuts(length, holes.map(func(hole: Rect2) -> Array: return [hole.position.x, hole.end.x]))
	var rows := _cuts(height, holes.map(func(hole: Rect2) -> Array: return [hole.position.y, hole.end.y]))
	var is_solid := func(column: int, row: int) -> bool:
		if column < 0 or row < 0 or column >= columns.size() - 1 or row >= rows.size() - 1:
			return false
		var center := Vector2(columns[column] + columns[column + 1], rows[row] + rows[row + 1]) / 2.0
		return not holes.any(func(hole: Rect2) -> bool: return hole.has_point(center))

	var tools: Array[SurfaceTool] = []
	for surface in 3:
		tools.append(SurfaceTool.new())
		tools[surface].begin(Mesh.PRIMITIVE_TRIANGLES)
	for column in columns.size() - 1:
		for row in rows.size() - 1:
			if not is_solid.call(column, row):
				continue
			var left := columns[column]
			var right := columns[column + 1]
			var bottom := rows[row]
			var top := rows[row + 1]
			_add_face(tools[INNER], Vector3(left, bottom, HALF), Vector3(right, top, HALF), Vector3.BACK)
			_add_face(tools[OUTER], Vector3(left, bottom, -HALF), Vector3(right, top, -HALF), Vector3.FORWARD)
			if not is_solid.call(column - 1, row):
				_add_face(tools[EDGE], Vector3(left, bottom, -HALF), Vector3(left, top, HALF), Vector3.LEFT)
			if not is_solid.call(column + 1, row):
				_add_face(tools[EDGE], Vector3(right, bottom, -HALF), Vector3(right, top, HALF), Vector3.RIGHT)
			if not is_solid.call(column, row - 1):
				_add_face(tools[EDGE], Vector3(left, bottom, -HALF), Vector3(right, bottom, HALF), Vector3.DOWN)
			if not is_solid.call(column, row + 1):
				_add_face(tools[EDGE], Vector3(left, top, -HALF), Vector3(right, top, HALF), Vector3.UP)

	var mesh := ArrayMesh.new()
	for surface in 3:
		tools[surface].commit(mesh)
	return mesh


static func _cuts(end: float, edges: Array) -> Array[float]:
	var cuts: Array[float] = [0.0, end]
	for pair: Array in edges:
		for edge: float in pair:
			if edge > 0.001 and edge < end - 0.001 and not edge in cuts:
				cuts.append(edge)
	cuts.sort()
	return cuts


# Os dois cantos opostos e a normal bastam para achar os outros dois.
static func _add_face(tool: SurfaceTool, from: Vector3, to: Vector3, normal: Vector3) -> void:
	var up := Vector3.UP if normal.y == 0.0 else Vector3.BACK
	var side := up.cross(normal)
	var size := to - from
	var corner := from if side.dot(size) > 0.0 else from + side * side.dot(size)
	var across := side * absf(side.dot(size))
	var along := up * up.dot(size)
	var corners: Array[Vector3] = [corner, corner + along, corner + along + across, corner + across]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(corners[i].dot(side), -corners[i].dot(up)))
		tool.add_vertex(corners[i])
