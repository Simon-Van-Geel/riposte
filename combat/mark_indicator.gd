## Anneau au sol qui montre qu'un ennemi porte la Marque de l'Assassin.
##
## Suit l'ennemi et disparaît seul à la fin de la Marque.
class_name MarkIndicator
extends GroundRing

const RING_MARGIN: float = 0.35
const RING_WIDTH: float = 0.14

var _health: HealthComponent = null


## Ajoute l'anneau sous [param enemy], sauf s'il en a déjà un.
static func attach(enemy: Node3D, health: HealthComponent, color: Color, ground_y: float) -> void:
	for child: Node in enemy.get_children():
		if child is MarkIndicator and not child.is_queued_for_deletion():
			return
	var ring := MarkIndicator.new()
	ring.name = "MarkIndicator"
	ring._health = health
	ring._setup(enemy, color.lightened(0.25), RING_MARGIN, RING_WIDTH, ground_y)


func _process(delta: float) -> void:
	if not is_instance_valid(_health) or not _health.is_marked():
		queue_free()
		return
	super(delta)
