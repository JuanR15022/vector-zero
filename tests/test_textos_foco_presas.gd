extends RefCounted
## v1.2 · Todos los textos nuevos del foco y de las presas tienen su fila es/en en i18n/textos.csv y sus marcadores % se pueden
## formatear (un texto mal escapado rompería el cartel en pleno vuelo).


func test_textos_es_y_en(_arbol: SceneTree) -> String:
	var esperados: Dictionary = {"HUD_FOCO": [], "HUD_FOCO_AGOTADO": [], "OPC_ACC_FOCO": [], "OPC_ACC_FOCO_NOTA": [25],
		"OBJ_CACERIA_NOVATO": [], "OBJ_CACERIA_MEDIO": [], "OBJ_CACERIA_AS": [], "HUD_PRESA_NOVATO": [], "HUD_PRESA_MEDIO": [],
		"HUD_PRESA_AS": [], "HUD_PRESA_ESCAPO": [], "HUD_PRESA_FLOTANTE": [600], "HUD_PRESA_DERRIBADA": [600],
		"HUD_PRESA_DERRIBADA_CR": [600, 80], "HUD_PRESA_REFUERZOS": [], "RADIO_PRESA_NOVATO": [], "RADIO_PRESA_MEDIO": [],
		"RADIO_PRESA_AS": [], "RADIO_PRESA_ESCAPO": [], "RADIO_PRESA_DERRIBADA": [], "PRESA_NIVEL_NOVATO": [],
		"PRESA_NIVEL_MEDIO": [], "PRESA_NIVEL_AS": [], "HUD_DESAFIO_CACERIA_INICIO": [1, 3], "HUD_DESAFIO_CACERIA_HUD": [1, 3, "AS", 40],
		"HUD_DESAFIO_CACERIA_RECORD": ["1:02.3"], "HUD_DESAFIO_CACERIA_TIEMPO": ["1:02.3"], "HUD_DESAFIO_CACERIA_FIN": []}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return "no se puede leer i18n/textos.csv"
	var filas: Dictionary = {}
	while not archivo.eof_reached():
		var linea: PackedStringArray = archivo.get_csv_line()
		if linea.size() >= 3:
			filas[linea[0]] = linea
	for clave: String in esperados:
		if not filas.has(clave):
			return "falta la fila %s" % clave
		var fila: PackedStringArray = filas[clave]
		for columna: int in [1, 2]:
			if fila[columna].strip_edges().is_empty():
				return "%s sin texto en la columna %d" % [clave, columna]
			var args: Array = esperados[clave]
			if not args.is_empty():
				var formateado: String = fila[columna] % args
				if formateado.is_empty():
					return "%s no se puede formatear" % clave
	return ""
