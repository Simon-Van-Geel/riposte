## Anneau blanc sous l'ennemi sélectionné. Plus fin que celui de la Marque, et à l'intérieur : les deux se voient.
class_name SelectionRing
extends GroundRing

const COLOR: Color = Color(1.0, 1.0, 1.0)
const RING_MARGIN: float = 0.16
const RING_WIDTH: float = 0.08


static func attach(enemy: Node3D, ground_y: float) -> SelectionRing:
	var ring := SelectionRing.new()
	ring.name = "SelectionRing"
	ring._setup(enemy, COLOR, RING_MARGIN, RING_WIDTH, ground_y)
	return ring
