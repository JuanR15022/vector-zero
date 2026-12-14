class_name DatosGaleria
extends RefCounted
## Fichas de la Galería de Modelos 3D (GDD §10.3): 6 naves, 15 enemigos (10 + 5 de la v1.2) y 6 jefes. Cada ficha se desbloquea al
## derrotar la unidad (naves: al desbloquear la nave) o al reunir Núcleos de Datos: 5 las naves, 15 los enemigos y
## 30 los jefes. `modelo` = id del visual (Modelos / Mallas) que mostrará el visor; `nombre` y `texto` = claves tr.
## Condiciones (basta UNA; las evalúa Progreso.cumple): nave (desbloqueada), derrotado (tipo o id de jefe), nucleos.

const ORDEN: Array[StringName] = [
	&"vector", &"cernicalo", &"colibri", &"bastion", &"condor", &"fenix",
	&"caza", &"enjambre", &"interceptor", &"torreta", &"kamikaze", &"minador", &"portador", &"canonera", &"fragata", &"espectro",
	&"divisor", &"ariete", &"francotirador", &"bloqueador", &"vesper",
	&"j1", &"j2", &"j3", &"j4", &"j5", &"j6",
]

const NUCLEOS: Dictionary = {&"nave": 5, &"enemigo": 15, &"jefe": 30}

const FICHAS: Dictionary = {
	&"vector": {"clase": &"nave", "nombre": "NAVE_ALBATROS", "texto": "GALERIA_VECTOR", "modelo": &"nave"},
	&"cernicalo": {"clase": &"nave", "nombre": "NAVE_CERNICALO", "texto": "GALERIA_CERNICALO", "modelo": &"nave"},
	&"colibri": {"clase": &"nave", "nombre": "NAVE_COLIBRI", "texto": "GALERIA_COLIBRI", "modelo": &"nave"},
	&"bastion": {"clase": &"nave", "nombre": "NAVE_BASTION", "texto": "GALERIA_BASTION", "modelo": &"nave"},
	&"condor": {"clase": &"nave", "nombre": "NAVE_CONDOR", "texto": "GALERIA_CONDOR", "modelo": &"nave"},
	&"fenix": {"clase": &"nave", "nombre": "NAVE_FENIX", "texto": "GALERIA_FENIX", "modelo": &"nave"},
	&"caza": {"clase": &"enemigo", "nombre": "ENEMIGO_CAZA", "texto": "GALERIA_CAZA", "modelo": &"caza"},
	&"enjambre": {"clase": &"enemigo", "nombre": "ENEMIGO_ENJAMBRE", "texto": "GALERIA_ENJAMBRE", "modelo": &"enjambre"},
	&"interceptor": {"clase": &"enemigo", "nombre": "ENEMIGO_INTERCEPTOR", "texto": "GALERIA_INTERCEPTOR", "modelo": &"interceptor"},
	&"torreta": {"clase": &"enemigo", "nombre": "ENEMIGO_TORRETA", "texto": "GALERIA_TORRETA", "modelo": &"torreta"},
	&"kamikaze": {"clase": &"enemigo", "nombre": "ENEMIGO_KAMIKAZE", "texto": "GALERIA_KAMIKAZE", "modelo": &"kamikaze"},
	&"minador": {"clase": &"enemigo", "nombre": "ENEMIGO_MINADOR", "texto": "GALERIA_MINADOR", "modelo": &"minador"},
	&"portador": {"clase": &"enemigo", "nombre": "ENEMIGO_PORTADOR", "texto": "GALERIA_PORTADOR", "modelo": &"portador"},
	&"canonera": {"clase": &"enemigo", "nombre": "ENEMIGO_CANONERA", "texto": "GALERIA_CANONERA", "modelo": &"canonera"},
	&"fragata": {"clase": &"enemigo", "nombre": "ENEMIGO_FRAGATA", "texto": "GALERIA_FRAGATA", "modelo": &"fragata"},
	&"espectro": {"clase": &"enemigo", "nombre": "ENEMIGO_ESPECTRO", "texto": "GALERIA_ESPECTRO", "modelo": &"espectro"},
	# v1.2 · Enemigos nuevos (paquete P). VESPER solo se desbloquea al derribarlo de verdad (m5) o con 15 Núcleos.
	&"divisor": {"clase": &"enemigo", "nombre": "ENEMIGO_DIVISOR", "texto": "GALERIA_DIVISOR", "modelo": &"divisor"},
	&"ariete": {"clase": &"enemigo", "nombre": "ENEMIGO_ARIETE", "texto": "GALERIA_ARIETE", "modelo": &"ariete"},
	&"francotirador": {"clase": &"enemigo", "nombre": "ENEMIGO_FRANCOTIRADOR", "texto": "GALERIA_FRANCOTIRADOR", "modelo": &"francotirador"},
	&"bloqueador": {"clase": &"enemigo", "nombre": "ENEMIGO_BLOQUEADOR", "texto": "GALERIA_BLOQUEADOR", "modelo": &"bloqueador"},
	&"vesper": {"clase": &"enemigo", "nombre": "ENEMIGO_VESPER", "texto": "GALERIA_VESPER", "modelo": &"vesper"},
	&"j1": {"clase": &"jefe", "nombre": "JEFE_J1", "texto": "GALERIA_J1", "modelo": &"j1"},
	&"j2": {"clase": &"jefe", "nombre": "JEFE_J2", "texto": "GALERIA_J2", "modelo": &"j2"},
	&"j3": {"clase": &"jefe", "nombre": "JEFE_J3", "texto": "GALERIA_J3", "modelo": &"j3"},
	&"j4": {"clase": &"jefe", "nombre": "JEFE_J4", "texto": "GALERIA_J4", "modelo": &"j4"},
	&"j5": {"clase": &"jefe", "nombre": "JEFE_J5", "texto": "GALERIA_J5", "modelo": &"j5"},
	&"j6": {"clase": &"jefe", "nombre": "JEFE_J6", "texto": "GALERIA_J6", "modelo": &"j6"},
}


static func ficha(id: StringName) -> Dictionary:
	return FICHAS.get(id, {})


## Condición de desbloqueo de la ficha (para Progreso.cumple).
static func desbloqueo(id: StringName) -> Dictionary:
	var f: Dictionary = ficha(id)
	if f.is_empty():
		return {"nucleos": 1000000}
	var clase: StringName = f["clase"]
	var condicion: Dictionary = {"nucleos": int(NUCLEOS[clase])}
	if clase == &"nave":
		condicion["nave"] = String(id)
	else:
		condicion["derrotado"] = String(id)
	return condicion
