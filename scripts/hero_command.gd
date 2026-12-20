class_name HeroCommand
extends RefCounted
## HeroCommand: what a player wants their hero to do this frame.
##
## The hero only ever listens to these commands. Today they come from the
## touch screen or keyboard. For online co-op later, they can come from
## another phone over the network without changing the hero at all.

var move := Vector2.ZERO
var attack_held := false
var dodge := false
var skill := false
var item := false
