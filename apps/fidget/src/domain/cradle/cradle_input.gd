class_name CradleInput
extends RefCounted
## What acts on the cradle during one step.

## Pull on the balls in the plane they swing in (m/s2).
var pull := Vector2(0.0, -9.81)
## Ball -> the string angle a finger holds it at.
var held := {}
var hand_over := false
