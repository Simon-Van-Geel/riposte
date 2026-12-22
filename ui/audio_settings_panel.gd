## Réglages de volume, partagés par le menu principal et le menu de pause.
##
## Se pose sur un panneau qui contient AudioVBox, avec un texte et un curseur par volume.
class_name AudioSettingsPanel
extends PanelContainer

@onready var _master_label: Label = $AudioVBox/MasterVolumeLabel
@onready var _master_slider: HSlider = $AudioVBox/MasterSlider
@onready var _sfx_label: Label = $AudioVBox/SfxVolumeLabel
@onready var _sfx_slider: HSlider = $AudioVBox/SfxSlider
@onready var _music_label: Label = $AudioVBox/MusicVolumeLabel
@onready var _music_slider: HSlider = $AudioVBox/MusicSlider


func _ready() -> void:
	_master_slider.value_changed.connect(_on_master_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_music_slider.value_changed.connect(_on_music_changed)
	for slider: HSlider in [_master_slider, _sfx_slider, _music_slider]:
		slider.drag_ended.connect(_on_drag_ended.bind(slider))
	refresh()


## Aligne les curseurs et les textes sur les volumes actuels.
func refresh() -> void:
	_master_slider.set_value_no_signal(AudioManager.get_master_volume())
	_sfx_slider.set_value_no_signal(AudioManager.get_sfx_volume())
	_music_slider.set_value_no_signal(SaveManager.get_music_volume())
	_update_labels()


func save() -> void:
	AudioManager.save_audio_settings()
	SaveManager.save_music_volume()


func _update_labels() -> void:
	_master_label.text = "Volume Général : %d%%" % roundi(_master_slider.value * 100.0)
	_sfx_label.text = "Volume Effets (SFX) : %d%%" % roundi(_sfx_slider.value * 100.0)
	_music_label.text = "Volume Musique : %d%%" % roundi(_music_slider.value * 100.0)


func _on_master_changed(value: float) -> void:
	AudioManager.set_master_volume(value)
	_update_labels()


func _on_sfx_changed(value: float) -> void:
	AudioManager.set_sfx_volume(value)
	_update_labels()


func _on_music_changed(value: float) -> void:
	SaveManager.set_music_volume(value)
	_update_labels()


func _on_drag_ended(value_changed: bool, slider: HSlider) -> void:
	if not value_changed:
		return
	save()
	# Fait entendre le nouveau volume des effets.
	if slider == _sfx_slider:
		AudioManager.play_sfx("ui_click")
