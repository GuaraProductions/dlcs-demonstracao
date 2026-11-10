class_name BrandTone
extends RefCounted
## Cor de estado dos chips, etiquetas e pontos. Cada tom tem uma variação de tipo no tema
## (ui/theme/brand.tres), com o nome do prefixo + o nome do tom: "Chip" + "Ok" = "ChipOk".

enum Tone { DIM, GODOT, OK, DANGER }

const NAMES := {
	Tone.DIM: "Dim",
	Tone.GODOT: "Godot",
	Tone.OK: "Ok",
	Tone.DANGER: "Danger",
}


## Nome da variação do tema: variation("Chip", Tone.OK) -> "ChipOk".
static func variation(prefix: String, tone: Tone) -> StringName:
	return StringName(prefix + NAMES[tone])
