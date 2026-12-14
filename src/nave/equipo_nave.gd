class_name EquipoNave
extends RefCounted
## Armas temporales y especiales de la nave (GDD §3.1-3.2), puro y testeable. Lo usa Nave y lo lee el HUD:
##   `laser` 0 base / 1 reforzado / 2 hiper (DatosArmas.LASER_NIVELES) y `laser_restante` (s; 0 = sin límite),
##   `emp` cargas de Bomba EMP (máx. `emp_max`, de la nave) y `emp_enfriamiento` (s).
## El láser baja 1 escalón si el daño llega al casco o cuando se le acaba el tiempo.

var laser: int = 0
var laser_restante: float = 0.0
var emp: int = 0
var emp_max: int = 3
var emp_enfriamiento: float = 0.0
## Contramedidas / bengalas (fase 10): munición limitada con recarga automática.
var bengalas: int = 0
var bengalas_max: int = 4
var bengala_recarga: float = 0.0
var bengala_enfriamiento: float = 0.0


func _init(datos_nave: Dictionary = {}) -> void:
	emp_max = int(datos_nave.get("emp_max", 3))
	bengalas_max = int(datos_nave.get("bengalas_max", int(DatosArmas.CONTRAMEDIDAS["cargas_max"])))
	reiniciar()


## Estado al empezar la misión o al reaparecer.
func reiniciar() -> void:
	poner_laser(0)
	emp = mini(emp_max, int(DatosArmas.EMP["iniciales"]))
	emp_enfriamiento = 0.0
	bengalas = bengalas_max
	bengala_recarga = 0.0
	bengala_enfriamiento = 0.0


## Al reaparecer: el láser vuelve a base y las cargas EMP no bajan de las iniciales.
func al_revivir() -> void:
	poner_laser(0)
	emp = maxi(emp, mini(emp_max, int(DatosArmas.EMP["iniciales"])))
	emp_enfriamiento = 0.0
	bengalas = bengalas_max
	bengala_recarga = 0.0
	bengala_enfriamiento = 0.0


static func laser_max() -> int:
	return DatosArmas.LASER_NIVELES.size() - 1


func nivel_laser() -> Dictionary:
	return DatosArmas.LASER_NIVELES[laser]


## Clave tr del indicador del HUD (BASE / REF / HIPER).
func clave_laser() -> String:
	return String(nivel_laser()["hud"])


func poner_laser(nivel: int) -> void:
	laser = clampi(nivel, 0, laser_max())
	laser_restante = float(nivel_laser()["duracion"])


func avanzar(delta: float) -> void:
	emp_enfriamiento = maxf(0.0, emp_enfriamiento - delta)
	bengala_enfriamiento = maxf(0.0, bengala_enfriamiento - delta)
	if bengalas < bengalas_max:
		var total_rec: float = float(DatosArmas.CONTRAMEDIDAS["recarga"])
		if bengala_recarga <= 0.0:
			bengala_recarga = total_rec
		bengala_recarga -= delta
		if bengala_recarga <= 0.0:
			bengalas += 1
			bengala_recarga = total_rec if bengalas < bengalas_max else 0.0
	else:
		bengala_recarga = 0.0
	if laser > 0 and laser_restante > 0.0:
		laser_restante -= delta
		if laser_restante <= 0.0:
			poner_laser(laser - 1)


## El daño llegó al casco: el láser baja un escalón (GDD §14.5).
func golpe_casco() -> void:
	if laser > 0:
		poner_laser(laser - 1)


func puede_emp() -> bool:
	return emp > 0 and emp_enfriamiento <= 0.0


## Gasta una carga; devuelve false si no había o está en enfriamiento.
func usar_emp() -> bool:
	if not puede_emp():
		return false
	emp -= 1
	emp_enfriamiento = float(DatosArmas.EMP["enfriamiento"])
	return true


func puede_bengalas() -> bool:
	return bengalas > 0 and bengala_enfriamiento <= 0.0


func usar_bengalas() -> bool:
	if not puede_bengalas():
		return false
	bengalas -= 1
	bengala_enfriamiento = float(DatosArmas.CONTRAMEDIDAS["enfriamiento"])
	if bengala_recarga <= 0.0:
		bengala_recarga = float(DatosArmas.CONTRAMEDIDAS["recarga"])
	return true


func fraccion_recarga_bengala() -> float:
	if bengalas >= bengalas_max or bengala_recarga <= 0.0:
		return 0.0
	var total_rec: float = maxf(float(DatosArmas.CONTRAMEDIDAS["recarga"]), 0.1)
	return clampf(1.0 - bengala_recarga / total_rec, 0.0, 1.0)


## Aplica un recogible (DatosRecogibles) y devuelve lo que la nave tiene que aplicar fuera de aquí:
## {"puntos": int, "casco": float, "escudo": float (puntos), "escudo_fraccion": float, "misiles": int (-1 = lleno)}.
func aplicar(id: StringName) -> Dictionary:
	var efecto: Dictionary = {"puntos": 0, "casco": 0.0, "escudo": 0.0, "escudo_fraccion": 0.0, "misiles": 0}
	var def: Dictionary = DatosRecogibles.tipo(id)
	if def.is_empty():
		return efecto
	var lleno: bool = false
	if def.has("laser_sube"):
		if laser >= laser_max():
			lleno = true
		else:
			poner_laser(laser + int(def["laser_sube"]))
	if def.has("laser_fija"):
		if laser >= int(def["laser_fija"]):
			lleno = true
		else:
			poner_laser(int(def["laser_fija"]))
	if def.has("emp"):
		if emp >= emp_max:
			lleno = true
		else:
			emp = mini(emp_max, emp + int(def["emp"]))
	efecto["casco"] = float(def.get("casco", 0.0))
	efecto["escudo"] = float(def.get("escudo", 0.0))
	efecto["misiles"] = int(def.get("misiles", 0))
	if lleno:
		efecto["puntos"] = int(def.get("lleno_puntos", 0))
		efecto["escudo_fraccion"] = float(def.get("lleno_escudo", 0.0))
	return efecto
