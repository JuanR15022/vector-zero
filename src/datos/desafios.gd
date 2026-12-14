class_name DatosDesafios
extends RefCounted
## Desafíos de Zona de Vuelo Libre (GDD §10.2): 2 por mapa (12 en total), 150 créditos la primera vez que se superan.
##   anillos: Circuito de Anillos contrarreloj. Pasar el primer anillo arranca el reloj; hay que cruzarlos en orden
##            antes de `tiempo` s (si se acaba, vuelve a empezar). Los puntos son locales al centro de la zona abierta
##            (como los de datos/misiones), con holgura de >= 25 m a las rocas gigantes y 40 m a blancos y secretos.
##   balizas: Cacería de Balizas: destruir las 6 balizas ocultas (pulso sonoro cuando la nave está cerca).
##   caceria: (v1.2) Cacería de Presas: tres aeronaves huyen una tras otra (novato, medio y as: DatosPresas.DESAFIO) y hay
##            que derribarlas antes de que escapen; el récord es el tiempo total (se guarda por misión).
## Los dos primeros son 2 por mapa (12 en total); el de presas (v1.2) es un tercero por mapa, con el mismo pago.

const IDS: Array[StringName] = [&"anillos", &"balizas", &"caceria"]

const GENERAL: Dictionary = {
	"pago": 150,
	# Radio del anillo (m) que hay que atravesar y anillos que se ven por delante del siguiente.
	"radio_anillo": 16.0,
	"anillos_visibles": 3,
	# Baliza: vida, tamaño y pulso sonoro (cada `pulso` s si está a menos de `pulso_alcance` m).
	"baliza_vida": 60.0,
	"baliza_tamano": 6.0,
	"pulso": 1.6,
	"pulso_alcance": 260.0,
	# Pinturas: desafíos superados para Cian Ártico (GDD §10.3).
	"para_pintura": 6,
	# Margen de reserva de rocas alrededor de anillos y balizas (m).
	"reserva_radio": 40.0,
}

const MAPAS: Dictionary = {
	&"m1": {
		"anillos": {"tiempo": 75.0, "puntos": [Vector3(-197, -6, -206), Vector3(-178, -66, -248), Vector3(-31, -76, -149), Vector3(178, -65, -228), Vector3(181, 73, -82), Vector3(147, 11, -65), Vector3(311, -4, -128), Vector3(163, 58, -35), Vector3(106, 35, 111), Vector3(42, -76, 174), Vector3(14, -49, 289), Vector3(-10, -12, 207), Vector3(-97, 22, 211), Vector3(-144, 23, 89)]},
		"balizas": {"puntos": [Vector3(0, -118, -330), Vector3(-310, 88, 310), Vector3(310, -88, 310), Vector3(300, 10, -58), Vector3(-310, 88, -310), Vector3(-92, -70, 260)]},
	},
	&"m2": {
		"anillos": {"tiempo": 85.0, "puntos": [Vector3(-177, -71, -76), Vector3(79, -80, -151), Vector3(327, 53, -233), Vector3(247, 28, -93), Vector3(392, -74, -140), Vector3(246, -77, -43), Vector3(215, -17, -12), Vector3(206, 31, 75), Vector3(211, -4, 258), Vector3(161, 28, 207), Vector3(1, -71, 167), Vector3(-116, 77, 177), Vector3(-263, 80, 152), Vector3(-240, 62, 94)]},
		"balizas": {"puntos": [Vector3(0, -108, -240), Vector3(-403, 100, 341), Vector3(403, 100, 341), Vector3(-403, 100, -341), Vector3(403, 100, -341), Vector3(-242, -20, 40)]},
	},
	&"m3": {
		"anillos": {"tiempo": 100.0, "puntos": [Vector3(-214, -26, -39), Vector3(-287, 12, -191), Vector3(-305, 102, -328), Vector3(-308, -22, -350), Vector3(-81, 64, -207), Vector3(177, 95, -159), Vector3(334, -29, -193), Vector3(286, 61, -103), Vector3(162, 36, 187), Vector3(113, 7, 347), Vector3(-15, 1, 396), Vector3(-129, 98, 429), Vector3(-169, -15, 443), Vector3(-149, 42, 167)]},
		"balizas": {"puntos": [Vector3(0, -143, -340), Vector3(-434, 125, 434), Vector3(434, -125, 434), Vector3(-434, 125, -434), Vector3(434, 125, -434), Vector3(-380, -168, 60)]},
	},
	&"m4": {
		"anillos": {"tiempo": 100.0, "puntos": [Vector3(-238, 119, -203), Vector3(-296, -13, -331), Vector3(-204, -98, -397), Vector3(62, -84, -500), Vector3(316, -101, -350), Vector3(273, 27, -158), Vector3(283, 13, 47), Vector3(241, -8, 327), Vector3(142, -52, 434), Vector3(104, -46, 377), Vector3(-30, 12, 322), Vector3(-67, 32, 257), Vector3(-182, 98, 207), Vector3(-316, -82, 16)]},
		"balizas": {"puntos": [Vector3(0, 148, -310), Vector3(-465, -138, 465), Vector3(465, -138, 465), Vector3(-465, -138, -465), Vector3(465, -138, -465), Vector3(440, 30, -112)]},
	},
	&"m5": {
		"anillos": {"tiempo": 90.0, "puntos": [Vector3(-223, 49, -1), Vector3(-120, 80, -149), Vector3(173, 69, -108), Vector3(222, 25, 47), Vector3(50, -43, 230), Vector3(-24, -32, 361), Vector3(-158, 40, 376), Vector3(-134, -98, 317), Vector3(-75, -27, 172), Vector3(-101, 96, 185), Vector3(-292, -71, 223), Vector3(-383, -11, 209), Vector3(-241, -15, 79), Vector3(-361, -49, 79)]},
		"balizas": {"puntos": [Vector3(-380, 113, -140), Vector3(434, -112, 372), Vector3(434, -112, -372), Vector3(-434, -112, 372), Vector3(0, -133, -270), Vector3(380, -20, -7)]},
	},
	&"m6": {
		"anillos": {"tiempo": 100.0, "puntos": [Vector3(-292, 44, -141), Vector3(-290, -89, -183), Vector3(-203, -26, -242), Vector3(-188, -109, -335), Vector3(-30, -69, -540), Vector3(148, -134, -344), Vector3(189, -36, -296), Vector3(290, -76, -235), Vector3(200, 78, -139), Vector3(312, 88, 151), Vector3(295, 5, 239), Vector3(131, 56, 203), Vector3(28, 127, 316), Vector3(-210, 60, 174)]},
		"balizas": {"puntos": [Vector3(0, 163, -340), Vector3(-496, -150, 496), Vector3(496, -150, 496), Vector3(-496, -150, -496), Vector3(496, -150, -496), Vector3(-460, 138, -40)]},
	},
}


static func de(mision: StringName) -> Dictionary:
	return MAPAS.get(mision, {})


static func tiene(mision: StringName) -> bool:
	return MAPAS.has(mision)
