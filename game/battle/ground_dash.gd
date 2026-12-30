extends RefCounted
## Native touch controls: battle_arena.nearby_dash_candidate, squad_ball.dash
## and advance_dash_windup. Velocities here are in board space.
const REACH := 136.
const SPEED := 620.
const WINDUP := 8./60.
const TRAVEL := .12
const COOLDOWN := 2.

static func start(board, team: Dictionary, requested: Dictionary) -> void:
	if team.highland or team.members.is_empty() or team.recover>0. or board.clock<team.dash_at: return
	if board.SkyRail.riding(team) or team.has("releasing"): return
	var target := requested
	var distance: float = REACH*board.HostScale
	if target.is_empty():
		for enemy: Dictionary in board.foes:
			if enemy.hp<=0.: continue
			var near: float = team.at.distance_to(enemy.at)-enemy.radius
			if near<=distance:
				target = enemy
				distance = near
	if target.is_empty(): return
	var gap: Vector2 = target.at-team.at
	if gap.length()<1. or gap.length()-target.get("radius",0.)>REACH*board.HostScale: return
	team.releasing = {"left":WINDUP,"speed":gap.normalized()*SPEED*board.HostScale+team.vel*.2,
		"ramp":target.get("ramp",-1),"road":target.get("road",-1)}
	team.erase("ground_run")
	team.dash_at = board.clock+COOLDOWN
	team.dash_period = COOLDOWN
	team.vel = Vector2.ZERO

static func windup(board, team: Dictionary, dt: float) -> float:
	if not team.has("releasing"): return dt
	var charge: Dictionary = team.releasing
	var wait := minf(dt,charge.left)
	charge.left -= wait
	if charge.left>0.000001: return 0.
	team.erase("releasing")
	team.vel = charge.speed
	team.facing = team.vel.normalized()
	board.SkyRail.aim(board,team,charge)
	team.pierce_until = board.clock+TRAVEL
	board._fx("dash",team.at,team.at+team.vel*TRAVEL,board.TeamColors[team.id],12.,.24)
	return maxf(0.,dt-wait)

static func offset(team: Dictionary, radius: float) -> Vector2:
	if not team.has("releasing"): return Vector2.ZERO
	var charge: Dictionary = team.releasing
	return -charge.speed.normalized()*radius*(16./30.)*pow(1.-charge.left/WINDUP,2.)
