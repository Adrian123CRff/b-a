class_name DungeonData
extends Resource
## Instancia PvE: una secuencia de oleadas y su botin.

@export var id: StringName
@export var display_name: String
@export var waves: Array[WaveData] = []
## Gear PvE que puede soltar al completarse.
@export var loot_table: Array[GearData] = []
