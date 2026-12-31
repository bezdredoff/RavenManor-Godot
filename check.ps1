param(
	[Parameter(Mandatory = $true)][string]$GodotPath
)

$ErrorActionPreference = 'Stop'
$projectPath = $PSScriptRoot
py -m unittest discover -s "$projectPath/tests/raven" -p test_vns5_contract.py
if ($LASTEXITCODE -ne 0) { throw 'VNS5 contract audit failed.' }
py -m unittest discover -s "$projectPath/tests/raven" -p test_game_qa_release_gate.py
if ($LASTEXITCODE -ne 0) { throw 'GAME-QA-01 release-gate runner contract failed.' }
py "$projectPath/scripts/raven/tools/reconcile_gap_statuses.py" --check
if ($LASTEXITCODE -ne 0) { throw 'Backlog gap status audit failed.' }
py "$projectPath/scripts/raven/tools/validate_backlog_dependencies.py"
if ($LASTEXITCODE -ne 0) { throw 'Backlog dependency graph audit failed.' }
py "$projectPath/scripts/raven/tools/validate_active_workstreams.py"
if ($LASTEXITCODE -ne 0) { throw 'Backlog workstreams audit failed.' }
py "$projectPath/scripts/raven/tools/validate_backlog_acceptance.py"
if ($LASTEXITCODE -ne 0) { throw 'P2 reentry/QA matrix audit failed.' }

function Invoke-GodotCheck {
	param([string]$Stage, [string[]]$Arguments, [string]$ExpectedOutput = '')
	$stdoutPath = [System.IO.Path]::GetTempFileName()
	$stderrPath = [System.IO.Path]::GetTempFileName()
	try {
		# Start-Process joins ArgumentList into one Windows command line. Quote
		# each token so a workspace containing spaces remains one --path value.
		$quotedArguments = $Arguments | ForEach-Object { '"' + $_.Replace('"', '\"') + '"' }
		$process = Start-Process -FilePath $GodotPath -ArgumentList $quotedArguments -Wait -PassThru -NoNewWindow `
			-RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
		$stdout = Get-Content -LiteralPath $stdoutPath -Raw
		$stderr = Get-Content -LiteralPath $stderrPath -Raw
		if ($null -eq $stderr) { $stderr = '' }
		if ($process.ExitCode -ne 0 -or $stderr -match 'SCRIPT ERROR:' -or $stderr.Contains('res://addons/vn_studio/res:') -or $stderr.Contains('Failed loading resource: res://addons/vn_studio/')) {
			throw "$Stage failed.`n$stdout`n$stderr"
		}
		if ($ExpectedOutput -and -not $stdout.Contains($ExpectedOutput)) {
			throw "$Stage did not report '$ExpectedOutput'.`n$stdout`n$stderr"
		}
		Write-Output "$Stage passed."
	}
	finally {
		Remove-Item -LiteralPath $stdoutPath, $stderrPath -Force -ErrorAction SilentlyContinue
	}
}

Invoke-GodotCheck 'Project import' @('--headless', '--editor', '--path', $projectPath, '--quit')
Invoke-GodotCheck 'GFX-07-01 Evelyn atlas reproducibility' @('--headless', '--path', $projectPath, '--script', 'res://assets/raven/chibi/evelyn/g1_candidate/repair_v1/bake_atlas.gd', '--quit-after', '300', '--', '--check') 'PASS: retained source reproduces baked atlas pixels and hashes'
Invoke-GodotCheck 'GFX-07-01 Evelyn preview' @('--headless', '--path', $projectPath, '--script', 'res://assets/raven/chibi/evelyn/g1_candidate/repair_v1/preview_smoke.gd', '--quit-after', '240') 'GFX-07-01 Evelyn preview PASS'
Invoke-GodotCheck 'GFX-07-01 Evelyn gameplay host' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/gfx_07_01_evelyn_gameplay_host_smoke.gd', '--quit-after', '300') 'GFX-07-01 Evelyn gameplay-host integration smoke passed'
Invoke-GodotCheck 'VN Studio Legacy Viewer synthetic' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_legacy_smoke.gd', '--quit-after', '120') 'Raven VN Studio read-only legacy viewer smoke passed'
Invoke-GodotCheck 'VN Studio draft overlay round-trip' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_drafts_smoke.gd', '--quit-after', '120') 'Raven VN Studio draft overlay round-trip smoke passed'
Invoke-GodotCheck 'VN Studio character catalog' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_catalog_smoke.gd', '--quit-after', '120') 'Raven VN Studio character library smoke passed'
Invoke-GodotCheck 'VN Studio story graph' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_story_graph_smoke.gd', '--quit-after', '120') 'Raven VN Studio story graph smoke passed'
Invoke-GodotCheck 'VN Studio conversion dry-run and export' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_migration_smoke.gd', '--quit-after', '120') 'Raven VN Studio migration dry-run and immutable export smoke passed'
Invoke-GodotCheck 'VN Studio old-save preview and semantic diff' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_save_position_smoke.gd', '--quit-after', '120') 'Raven VN Studio old-save position inspection smoke passed'
Invoke-GodotCheck 'VN Studio semantic replay parity' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_story_semantics_smoke.gd', '--quit-after', '120') 'Raven VN Studio data semantic parity replay smoke passed'
Invoke-GodotCheck 'VN Studio Raven Manor authoring' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_raven_story_smoke.gd', '--quit-after', '120') 'Raven VN Studio local story authoring and safe export smoke passed'
foreach ($script in @(
	'res://scripts/core/save_storage.gd',
	'res://scripts/raven/raven_ids.gd',
	'res://scripts/raven/raven_snapshot.gd',
	'res://scripts/raven/raven_reducer.gd',
	'res://scripts/raven/raven_campaign_store.gd',
	'res://scripts/raven/manor_navigation_graph.gd',
	'res://scripts/raven/manor_greybox.gd',
	'res://scripts/raven/prototype_launcher.gd',
	'res://scripts/raven/foundation_lab.gd',
	'res://scripts/raven/raven_match3_game.gd',
	'res://scripts/shared/upds/match3_game.gd',
	'res://scripts/shared/upds/dialogue_paging.gd',
	'res://scripts/shared/upds/player_preferences.gd',
	'res://scripts/shared/upds/seeded_random.gd',
	'res://scripts/ui/css_motion.gd',
	'res://scripts/match3/match3_board_shape.gd',
	'res://scripts/match3/match3_tile_motion_layer.gd',
	'res://scripts/match3/match3_tutorials.gd',
	'res://scripts/match3/match3_drag_model.gd',
	'res://scripts/match3/match3_mobile_layout.gd',
	'res://scripts/match3/match3_frame_visuals.gd',
	'res://scripts/match3/match3_board_presenter.gd',
	'res://scripts/match3/match3_screen_shell.gd',
	'res://scripts/raven/raven_match3_theme.gd',
	'res://scripts/raven/raven_menu_copy.gd',
	'res://scripts/raven/raven_settings_dialog.gd',
	'res://scripts/raven/raven_onboarding_dialog.gd',
	'res://scripts/raven/raven_audio_layer.gd',
	'res://scripts/raven/raven_audio_runtime.gd',
	'res://scripts/raven/upds_match3_campaign_adapter.gd',
	'res://scripts/raven/raven_vn_player.gd',
	'res://scripts/raven/raven_production_localization.gd',
	'res://scripts/raven/hall_tea_vn.gd',
	'res://scripts/raven/raven_slice_director.gd',
	'res://scripts/raven/vertical_slice.gd',
	'res://scripts/raven/content_preview.gd',
	'res://scripts/raven/season1_map_greybox.gd'
)) {
	Invoke-GodotCheck "Parse $script" @('--headless', '--check-only', '--path', $projectPath, '--script', $script)
}
Invoke-GodotCheck 'Raven foundation smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/raven_foundation_smoke.gd', '--quit-after', '120') 'Raven Manor foundation smoke passed'
Invoke-GodotCheck 'CODE-07-02 restoration restore/snapshot' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/restoration_restore_smoke.gd', '--quit-after', '120') 'Raven Manor restoration restore/snapshot characterization smoke passed'
Invoke-GodotCheck 'Raven navigation graph smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/manor_navigation_graph_smoke.gd', '--quit-after', '120') 'Raven Manor authored navigation graph smoke passed'
Invoke-GodotCheck 'Prototype Lab smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/prototype_lab_smoke.gd', '--quit-after', '120') 'Raven Manor Prototype Lab smoke passed'
Invoke-GodotCheck 'UPDS engine port parity smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/upds_core_reuse_smoke.gd', '--quit-after', '120') 'Raven Manor UPDS core reuse smoke passed'
Invoke-GodotCheck 'UPDS M3 visual primitives' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/upds_match3_visual_primitives_smoke.gd', '--quit-after', '120') 'Raven Manor UPDS Match-3 visual primitives smoke passed'
Invoke-GodotCheck 'UPDS Match-3 full-screen layout' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/match3_upds_shell_smoke.gd', '--quit-after', '180') 'Raven UPDS-style Match-3 full-screen layout smoke passed'
Invoke-GodotCheck 'UPDS Match3 interactive board' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/upds_match3_interactive_board_smoke.gd', '--quit-after', '120') 'Raven Manor UPDS interactive Match-3 board smoke passed'
Invoke-GodotCheck 'UPDS M3 help, blockers and retry' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/upds_match3_presentation_states_smoke.gd', '--quit-after', '120') 'Raven Manor UPDS Match-3 help, objectives, special/blocker and retry smoke passed'
Invoke-GodotCheck 'UPDS Match3 frame FX / blocker segments' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/upds_match3_frame_fx_smoke.gd', '--quit-after', '4000') 'Raven Manor UPDS special-impact and blocker-segment settle smoke passed'
Invoke-GodotCheck 'CODE-02D mobile HUD and safe-area' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/upds_match3_mobile_hud_smoke.gd', '--quit-after', '120') 'Raven Manor CODE-02D mobile HUD layout and safe-area smoke passed'
Invoke-GodotCheck 'Match3 direct QA Content Preview' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/content_preview_match3_qa_smoke.gd', '--quit-after', '120') 'Raven Manor Match-3 QA shortcut and UPDS Content Preview parity smoke passed.'
Invoke-GodotCheck 'Device matrix reachability' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/device_matrix_reachability_smoke.gd', '--quit-after', '240') 'Raven Manor device matrix 320/390/430 reachability smoke passed'
Invoke-GodotCheck 'RM-VS-01 vertical slice smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vertical_slice_smoke.gd', '--quit-after', '120') 'Raven Manor RM-VS-01 smoke passed'
Invoke-GodotCheck 'Main menu settings smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/main_menu_smoke.gd', '--quit-after', '120') 'Raven Manor main menu and Prototype Lab navigation smoke passed'
Invoke-GodotCheck 'GAME-QA-02 normal menu entry boundary' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/game_qa_02_menu_boundary_smoke.gd', '--quit-after', '240') 'GAME-QA-02 menu blocked-receipt fail-closed, approved real map entry and recovery smoke passed'
Invoke-GodotCheck 'Main menu UPDS failure-mode parity' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/main_menu_upds_parity_smoke.gd', '--quit-after', '180') 'Raven main menu UPDS failure-mode parity smoke passed'

Invoke-GodotCheck 'G2 navigation source fails closed' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/map_game_01a_navigation_source_smoke.gd', '--quit-after', '300') 'MAP-GAME-01A navigation source adapter smoke passed'
Invoke-GodotCheck 'G2 route transition and safe anchor' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/map_qa_06_room_transitions_smoke.gd', '--quit-after', '150') 'Raven MAP-QA-06 authored room transition smoke passed'
Invoke-GodotCheck 'G2 multi-room draft path (TEST_ONLY)' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/map_qa_07b_integrated_first_floor_smoke.gd', '--quit-after', '240') 'Raven MAP-QA-07B integrated first-floor authored Onoe movement smoke passed'
Invoke-GodotCheck 'CODE-05-02/09D HC-CB architectural smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/map_qa_09d_hc_cb_architectural_smoke.gd', '--quit-after', '300') 'CODE-05-02/09D architectural review, paired technical travel, gates and fail-closed routes passed'
Invoke-GodotCheck 'G2 reward and restoration characterization' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/game_loop_characterization_smoke.gd', '--quit-after', '240') 'Raven Manor game loop characterization smoke passed'
Invoke-GodotCheck 'G2 save reload and Continue' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/session_lifecycle_e2e_smoke.gd', '--quit-after', '240') 'Raven Manor session lifecycle E2E smoke passed'
Invoke-GodotCheck 'Licences screen' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/licenses_smoke.gd', '--quit-after', '600') 'Raven licences screen smoke passed'
Invoke-GodotCheck 'Android Back button' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/back_button_smoke.gd', '--quit-after', '240') 'Raven Android Back button smoke passed'
Invoke-GodotCheck 'G2 pause and safe exit' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/game_pause_smoke.gd', '--quit-after', '120') 'Raven Manor save-and-exit pause smoke passed'
Invoke-GodotCheck 'G2 menu to existing Match-3 campaign' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/main_menu_match3_campaign_smoke.gd', '--quit-after', '180') 'Raven main menu Match-3 campaign entry smoke passed'
Invoke-GodotCheck 'G2 English VN locale' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_english_localization_smoke.gd', '--quit-after', '240') 'Raven English VN Studio localization smoke passed'
Invoke-GodotCheck 'G2 Belarusian VN locale' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_belarusian_localization_smoke.gd', '--quit-after', '240') 'Raven Belarusian VN Studio localization smoke passed'

Invoke-GodotCheck 'Narrative production contract smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/production_narrative_smoke.gd', '--quit-after', '120') 'Raven Manor production narrative contract smoke passed'

Invoke-GodotCheck 'VN background catalog / gallery' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_background_gallery_smoke.gd', '--quit-after', '120') 'Raven VN background registry and 9 textures PASS'
Invoke-GodotCheck 'VN Studio responsive layout' @('--headless', '--editor', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_layout_smoke.gd', '--quit-after', '120') 'Raven VN Studio responsive layout smoke passed'
Invoke-GodotCheck 'VN Studio asset registry' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_asset_registry_smoke.gd', '--quit-after', '120') 'Raven VN Studio asset registry read-only smoke passed'
Invoke-GodotCheck 'VN Studio staged image import safety' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_staged_image_smoke.gd', '--quit-after', '120') 'Raven VN Studio staged image import safety smoke passed'
Invoke-GodotCheck 'VN Studio orientation/templates/undo' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_stage_orientation_smoke.gd', '--quit-after', '180') 'Raven VN Studio VNS5-04A orientation/template/undo smoke passed'
Invoke-GodotCheck 'VN Studio stage-v2 sidecar/props' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_stage_v2_smoke.gd', '--quit-after', '240') 'Raven VN Studio VNS5-04B sidecar/focal/prop/z-order safety smoke passed'
Invoke-GodotCheck 'VN Studio micro-FX timeline' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_stage_fx_smoke.gd', '--quit-after', '240') 'Raven VN Studio VNS5-05A micro-FX timeline safety smoke passed'
Invoke-GodotCheck 'VN Studio VNS5-12 branch-and-FX draft demo' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_branch_demo_smoke.gd', '--quit-after', '240') 'Raven VN Studio three-way branch-and-FX draft-only demo smoke passed'
Invoke-GodotCheck 'VN Studio VNS5-09 full authoring save/reopen' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_full_authoring_e2e_smoke.gd', '--quit-after', '240') 'Raven VN Studio VNS5-09 full authoring round-trip smoke passed'
Invoke-GodotCheck 'VN Studio background-state preview' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_studio_backgrounds_smoke.gd', '--quit-after', '120') 'Raven VN Studio background-state preview smoke passed'
Invoke-GodotCheck 'Approved character art integration' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_character_art_smoke.gd', '--quit-after', '240') 'Raven approved character art smoke passed'
Invoke-GodotCheck 'Layered Hall VN pilot smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/hall_tea_vn_smoke.gd', '--quit-after', '120') 'Raven Manor Hall tea VN pilot smoke passed'
Invoke-GodotCheck 'Live Raven VN gameplay backgrounds' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_runtime_background_smoke.gd', '--quit-after', '240') 'Raven live VN background compositor passed'
Invoke-GodotCheck 'Hall VN runtime UI smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/hall_tea_vn_ui_smoke.gd', '--quit-after', '240') 'Raven Manor Hall VN UI runtime smoke passed'
Invoke-GodotCheck 'Whole season1 map smoke' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/season1_map_smoke.gd', '--quit-after', '120') 'Raven Manor continuous season1 map smoke passed'
Invoke-GodotCheck 'Campaign Season 1 executability audit' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/campaign_season1_audit_smoke.gd', '--quit-after', '240') 'Raven Manor campaign Season 1 audit passed'
Invoke-GodotCheck 'GAME-LOOP-01A hotspot to gameplay QA' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/game_loop_01a_hotspot_bridge_smoke.gd', '--quit-after', '240') 'Raven GAME-LOOP-01A hotspot-to-gameplay bridge smoke passed'
Invoke-GodotCheck 'GAME-LOOP-01 G2 isolated host and Continue' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/game_loop_g2_host_smoke.gd', '--quit-after', '360') 'GAME-LOOP-01 G2 isolated host/Continue/door/story/recovery smoke passed'
Invoke-GodotCheck 'Match-3 session persistence' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/match3_session_smoke.gd', '--quit-after', '180') 'Raven Match-3 session persistence and booster transaction smoke passed'
Invoke-GodotCheck 'Match-3 checkpoint' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/match3_checkpoint_smoke.gd', '--quit-after', '120') 'Raven Manor Match-3 replay checkpoint smoke passed'

Invoke-GodotCheck 'UPDS VN shell layout and input' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_shell_layout_smoke.gd', '--quit-after', '600') 'Raven UPDS VN shell layout and input smoke passed'
Invoke-GodotCheck 'VN game frame safe-area and locale overflow' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_shell_safe_area_smoke.gd', '--quit-after', '240') 'Raven VN game frame safe-area and locale overflow smoke passed'
Invoke-GodotCheck 'Runtime settings persistence and modal' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/runtime_settings_smoke.gd', '--quit-after', '240') 'Raven runtime settings persistence, modal and locale smoke passed'
Invoke-GodotCheck 'Replayable onboarding' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/onboarding_smoke.gd', '--quit-after', '240') 'Raven first-session and replayable onboarding smoke passed'
Invoke-GodotCheck 'Soundscape and audio runtime' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/audio_runtime_smoke.gd', '--quit-after', '1200') 'Raven soundscape, audio runtime, preference gating and focus smoke passed'

Invoke-GodotCheck 'VN portrait rig' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_portrait_rig_smoke.gd', '--quit-after', '600') 'Raven VN portrait rig smoke passed'
Invoke-GodotCheck 'VN living portraits' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_living_portraits_smoke.gd', '--quit-after', '600') 'Raven VN living portraits smoke passed'
Invoke-GodotCheck 'VN persisted read-only Skip' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_read_skip_smoke.gd', '--quit-after', '600') 'Raven VN persisted read-only Skip smoke passed'
Invoke-GodotCheck 'VN tri-locale save/reload parity' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_locale_save_parity_smoke.gd', '--quit-after', '240') 'Raven tri-locale VN save/reload parity smoke passed'
Invoke-GodotCheck 'Canonical-only VN runtime dispatch' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_production_runtime_dispatch_smoke.gd', '--quit-after', '240') 'Raven VN VNS5-06D2C approved-only runtime dispatch/save/locale/art smoke passed'
Invoke-GodotCheck 'GAME-QA-03 Chapter II-III production gate' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_chapters_ii_iii_production_gate_smoke.gd', '--quit-after', '240') 'GAME-QA-03 Chapter II-III source contract and SYNTHETIC Hall Tea smoke PASS; production Chapter II-III acceptance NOT claimed'

Invoke-GodotCheck 'Match-3 viewport pointer and modal' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/match3_viewport_input_smoke.gd', '--quit-after', '240') 'Raven Match-3 viewport pointer and modal smoke passed'

Invoke-GodotCheck 'GAME-LOOP-02 player map' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/game_loop_02_player_map_smoke.gd', '--quit-after', '300') 'GAME-LOOP-02 player map entry and production gate refresh smoke passed'

Invoke-GodotCheck 'MAP-PROD-01 candidate' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/map_prod_01_hc_cb_candidate_smoke.gd', '--quit-after', '300') 'MAP-PROD-01 candidate: Evelyn, 4 HC/CB directions, gates, relock, cancel, NO-GO and 65-degree art validation PASS'

Invoke-GodotCheck 'G2 production integration' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/game_loop_g2_production_integration_smoke.gd', '--quit-after', '1000') 'G2 production-contract integrated map, Evelyn, traversal, VN/Match-3, save/recovery and RU/BE/EN PASS'
Invoke-GodotCheck 'Chapter I map flow' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/chapter_one_map_flow_smoke.gd', '--quit-after', '1000') 'Chapter I map flow, Continue on every step and ending smoke passed'
Invoke-GodotCheck 'Chapter II map flow' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/chapter_two_map_flow_smoke.gd', '--quit-after', '1000') 'Chapter II map flow, Continue on every step and ending smoke passed'
Invoke-GodotCheck 'Chapter III map flow' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/chapter_three_map_flow_smoke.gd', '--quit-after', '1000') 'Chapter III map flow, Continue on every step and ending smoke passed'
Invoke-GodotCheck 'Chapter IV map flow' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/chapter_four_map_flow_smoke.gd', '--quit-after', '1000') 'Chapter IV map flow, Continue on every step and ending smoke passed'
Invoke-GodotCheck 'Chapter V map flow' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/chapter_five_map_flow_smoke.gd', '--quit-after', '1000') 'Chapter V map flow, Continue on every step and ending smoke passed'
Invoke-GodotCheck 'Chapter VI map flow' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/chapter_six_map_flow_smoke.gd', '--quit-after', '1000') 'Chapter VI map flow, Continue on every step and season ending smoke passed'
Invoke-GodotCheck 'Living manor map' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/map_live_01_smoke.gd', '--quit-after', '2000') 'Raven living manor map smoke passed'
Invoke-GodotCheck 'Eight ball and tarot' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/fortune_smoke.gd', '--quit-after', '2000') 'Raven fortune smoke passed'
Invoke-GodotCheck 'Even walking pace' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/walk_pace_smoke.gd', '--quit-after', '2500') 'Raven even walking pace smoke passed'
Invoke-GodotCheck 'Match-3 phone board and motion' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/match3_juice_smoke.gd', '--quit-after', '4000') 'Raven Match-3 phone board, tile motion and celebration smoke passed'
Invoke-GodotCheck 'Match-3 start card' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/match3_start_card_smoke.gd', '--quit-after', '4000') 'Raven Match-3 start card smoke passed'
Invoke-GodotCheck 'Match-3 busy board' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/match3_busy_board_smoke.gd', '--quit-after', '8000') 'Raven Match-3 busy board smoke passed'
Invoke-GodotCheck 'VN scene titles fit' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/vn_title_fit_smoke.gd', '--quit-after', '2000') 'Raven VN scene titles fit smoke passed'
Invoke-GodotCheck 'Player screens without stubs' @('--headless', '--path', $projectPath, '--script', 'res://tests/raven/player_screens_no_stubs_smoke.gd', '--quit-after', '4000') 'Raven player screens without developer stubs smoke passed'
