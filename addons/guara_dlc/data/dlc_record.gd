class_name DlcRecord
extends Resource
## O que aconteceu com UM pacote encontrado: instalado ou recusado, e em que passo.
## As telas de biblioteca e de fases mostram estes registros.

## Os quatro passos, na ordem em que o DlcManager executa.
enum Step { SIGNATURE, MOUNT, MANIFEST, LEVELS }
enum StepResult { OK, FAILED, SKIPPED }

@export var id := ""
## Nome do arquivo (ex.: "ilha_de_gelo.pck") ou o id, para DLCs da pasta do projeto.
@export var file_name := ""
@export var display_name := "Pacote desconhecido"
## Texto pronto para a tela: "v1.0.0" ou "sem manifesto".
@export var version_label := "sem manifesto"
@export var installed := false
## Motivo da recusa; vazio quando instalado.
@export var reason := ""
## Resultado de cada passo, indexado por Step.
@export var step_results: Array[int] = [StepResult.SKIPPED, StepResult.SKIPPED, StepResult.SKIPPED, StepResult.SKIPPED]
@export var levels := PackedStringArray()


## Passos antes de first_failed dão certo, ele falha e os seguintes são pulados.
## first_failed = Step.size() significa que tudo deu certo. skipped força "pulado".
func fill_steps(first_failed: int, skipped: Array[int] = []) -> void:
	for step in Step.size():
		if step < first_failed:
			step_results[step] = StepResult.OK
		elif step == first_failed:
			step_results[step] = StepResult.FAILED
		else:
			step_results[step] = StepResult.SKIPPED
	for step in skipped:
		step_results[step] = StepResult.SKIPPED


## A origem do pacote foi recusada antes de qualquer montagem (nada dele foi carregado)?
func rejected_before_mount() -> bool:
	return step_results[Step.SIGNATURE] == StepResult.FAILED
