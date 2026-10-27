class_name MatchSetup
extends RefCounted
## What the player picked on the menu. Plain data passed from the menu to the game.

const EASY := "easy"
const SMART := "smart"

var players := 4
var variant := GameVariant.CLASSIC
## True: seat 1 is the person on this phone and the rest are the computer.
## False: everyone shares this phone (pass and play).
var vs_computer := true
var difficulty := SMART
var teams := false
## Names for the seats in order, when known (a friend at the table); empty
## entries fall back to the usual names.
var names: Array[String] = []
