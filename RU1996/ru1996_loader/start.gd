extends Node
## A small, independent bootstrapper for the RU1996 translation only.
## It does not execute arbitrary third-party mods or modify the game pack.

const ARCHIVE_NAME := "Ru1996_v022_1.0.7.zip"
const ARCHIVE_HASH := "664489fb7ffd287a11ea602d25ccc6ec3b2541e91f44300b3f0b3ecd4e691985"
const SCRIPT_PATH := "res://mods/Ru1996/main.gd"
const DICT_PATH := "res://mods/Ru1996/ru.json"
const LOG_PATH := "user://ru1996_loader.log"
var status := "waiting"
var worker: Node

func _ready() -> void:
    call_deferred("_start_translation")

func _start_translation() -> void:
    if status != "waiting":
        return
    var log := FileAccess.open(LOG_PATH, FileAccess.WRITE)
    if log != null:
        log.store_line("RU1996 Loader 1.2")
        log.close()
    if get_tree().root.has_node("TheHomeMod") or ResourceLoader.exists(SCRIPT_PATH):
        _fail("Загрузка отменена: обнаружен другой загрузчик или уже подключённый перевод.")
        return
    var archive := ProjectSettings.globalize_path("res://mods/" + ARCHIVE_NAME)
    if not FileAccess.file_exists(archive) and not OS.has_feature("editor"):
        archive = OS.get_executable_path().get_base_dir().path_join("mods").path_join(ARCHIVE_NAME)
    if not FileAccess.file_exists(archive):
        _fail("Архив перевода не найден: mods/" + ARCHIVE_NAME)
        return
    if FileAccess.get_sha256(archive) != ARCHIVE_HASH:
        _fail("Архив не совпадает с проверенной версией 0.2.2.")
        return
    if not ProjectSettings.load_resource_pack(archive, false):
        _fail("Не удалось подключить архив перевода.")
        return
    if not FileAccess.file_exists(DICT_PATH):
        _fail("В архиве отсутствует словарь.")
        return
    var script := load(SCRIPT_PATH) as GDScript
    if script == null or not script.can_instantiate():
        _fail("Не удалось подготовить скрипт перевода.")
        return
    var instance = script.new()
    if not instance is Node:
        _fail("У модуля перевода неверный тип.")
        return
    worker = instance
    worker.name = "RussianTranslation"
    add_child(worker)
    status = "loaded"
    info("RU1996", "Перевод 0.2.2 подключён.")

func _fail(message: String) -> void:
    status = "skipped"
    info("ERROR", message)

func info(tag: String, message: String) -> void:
    var line := "[" + tag + "] " + message
    print(line)
    var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
    if f != null:
        f.seek_end()
        f.store_line(line)
        f.close()
