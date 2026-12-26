extends Area2D

signal destroyed(row: int, col: int)

var row: int
var col: int


func die():
	queue_free()
	destroyed.emit(row,col)
	
