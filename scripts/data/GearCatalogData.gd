class_name GearCatalogData
extends Resource
## Lista de todo el gear que existe en el juego.
##
## Se mantiene explicita (no se escanea la carpeta) porque en un juego
## exportado los .tres se renombran y DirAccess no los encuentra.

@export var items: Array[GearData] = []
