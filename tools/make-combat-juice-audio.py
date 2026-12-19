"""Build the FantasyForce WoW Arcane/Fire Mage Combat Juice audio pack (13 stereo 44.1 kHz OGGs).

Uses real recorded Sonniss #GameAudioGDC studio SFX (2015-2026) layered with Native Instruments
studio library recordings (strictly composite designed sounds, never raw NI files), processed
through a two-bus stereo AAA mastering chain (dedicated punchy upfront-beat transient bus +
sculpted dimensional arcane/fire body bus, bass harmonic excitation, mono sub <110 Hz crossover,
stereo M/S imaging, and LUFS + crisp True-Peak loudness leveling).

Run with the SoundLibrary Python venv:
  E:\\SoundLibrary\\venv\\Scripts\\python.exe -I tools/make-combat-juice-audio.py
"""
from __future__ import annotations

import json
import math
import shutil
import subprocess
from pathlib import Path

import numpy as np
import pedalboard
import pyloudnorm as pyln
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfiltfilt

SR = 48000
OUT_SR = 44100

REPO = Path(__file__).resolve().parent.parent
MEDIA_DIR = REPO / "addon" / "FantasyForce" / "Media"
SCRATCH_DIR = Path(r"E:\Proofer\Scratch\wow-mage-macros\2026-12-19-combat-juice\live4")
WAV_DIR = SCRATCH_DIR / "wav"
STAGED_DIR = SCRATCH_DIR / "sounds"

# Verified Sonniss #GameAudioGDC + Native Instruments studio source recordings
S = {
    # Sonniss Magic / Arcane / Plasma / Electric
    "arcane_doppler": r"E:\SoundLibrary\sonniss\2019\x\Part5\Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8\Sound Spark LLC – Magic Spells, Buffs and Attacks\Arcane_Spell_Doppler_Shift_03.wav",
    "dark_lifetap": r"E:\SoundLibrary\sonniss\2019\x\Part5\Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8\Sound Spark LLC – Magic Spells, Buffs and Attacks\Dark_Spell_Life_Tap_03.wav",
    "fire_dragontrap": r"E:\SoundLibrary\sonniss\2019\x\Part5\Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8\Sound Spark LLC – Magic Spells, Buffs and Attacks\Fire_Spell_Dragon_Trap_03.wav",
    "ice_buff": r"E:\SoundLibrary\sonniss\2019\x\Part5\Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8\Sound Spark LLC – Magic Spells, Buffs and Attacks\Ice_Spell_Ice_Spell_Buff_Positive_02.wav",
    "dark_energy_atk": r"E:\SoundLibrary\sonniss\2023\x\Sonniss.com-GDC2023-GameAudioBundle8of14\Rogue Waves - Druid Magic\MAGEvil_Dark Spell Dark Energy Attack_RogueWaves_DruidMagic.wav",
    "elec_spell2": r"E:\SoundLibrary\sonniss\2023\x\Sonniss.com-GDC2023-GameAudioBundle2of14\David Dumais Audio - Magic Sound FX Pack 2\MagicPack2_ElectricitySpells_Spell2-002.wav",
    "elec_short08": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14\David Dumais Audio - Electricity Magic 1\Magic_Spells_CastShort_Electricity_General08.wav",
    "magic_expl19": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14\David Dumais Audio - Magic Sound FX Pack 1\Magic_Explosion_Short19.wav",
    "magic_trans03": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14\David Dumais Audio - Magic Sound FX Pack 1\Magic_Transformation03.wav",
    "heavy_magic_expl": r"E:\SoundLibrary\sonniss\2015\x\sonniss\Mechanical Wave - Sci-Fi-Invaders\Heavy Magical Explosion_SI 03.wav",
    "wap_spell_whoosh": r"E:\SoundLibrary\sonniss\2023\x\Sonniss.com-GDC2023-GameAudioBundle2of14\CB Sound Design - Whoosh And Push\W_a_P_Spell_Whoosh_19.wav",
    "wap_scifi_hit3": r"E:\SoundLibrary\sonniss\2023\x\Sonniss.com-GDC2023-GameAudioBundle2of14\CB Sound Design - Whoosh And Push\W_a_P_Sci_Fi_Hit_3.wav",
    "elec_surge04": r"E:\SoundLibrary\sonniss\2018\x\Sonniss.com - GDC 2018 - Game Audio Bundle Part 3of8\Sonniss.com - GDC 2018 - Game Audio Bundle Part 3of8\Gamemaster Audio - Magic and Spell Sounds\electric_surge_blast_04.wav",
    "esm_elec_imp01": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle2of5\Epic Stock Media - Elemental Mutation Whooshes and Impacts\ELECMisc_Impact Electric Tonal Deep Movement Motion Hiss Glitch 01_ESM_EMWI.wav",
    "inmotion_arc15": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle3of5\InMotionAudio - Arc\ELECArc_ArcDesign15_InMotionAudio_Arc.wav",
    "plasma_pulse05": r"E:\SoundLibrary\sonniss\2024\x\Sonniss.com-GDC2024-GameAudioBundle6of9\Rescopic Sound - Sci-Fi Energy Weapons\SCIWeap_Shot Pulse YR 05_RSCPC_SFEW.wav",
    "cannon_plasma10": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part9of14\SmartSoundFX - Futuristic\CANNON Plasma Shot Tonal High 10.wav",
    "weapon_plasma04": r"E:\SoundLibrary\sonniss\2017\x\Sonniss.com - GDC 2017 - Game Audio Bundle Part 5of9\Sonniss.com - GDC 2017 - Game Audio Bundle Part 5of9\MatiasMacSD - THE WEAPONS - SCI-FI WEAPONS\Weapon Bomb Explosion Sci-Fi Plasma-04.wav",
    "glass_dark_thrill": r"E:\SoundLibrary\sonniss\2024\x\Sonniss.com-GDC2024-GameAudioBundle2of9\Mechanical Wave - Glass\GLASTonl_Dark Tone Thrill_07_MWSFX_GL.wav",
    "glass_rev04": r"E:\SoundLibrary\sonniss\2024\x\Sonniss.com-GDC2024-GameAudioBundle2of9\Mechanical Wave - Glass\GLASMisc_Reverse Glass Effect_04_MWSFX_GL.wav",

    # Sonniss Fire / Solar / Flame / Detonation
    "esm_fire_growl03": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle2of5\Epic Stock Media - Elemental Mutation Whooshes and Impacts\FIREWhsh_Whoosh Fire Deep Growl Monster Saturated Crisp 03_ESM_EMWI.wav",
    "bz_fire_whoosh003": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part2of14\Bluezone - Mountain Dweller - Orc Sound Effects\Bluezone_BC0261_mountain_dweller_texture_fire_whoosh_003.wav",
    "firestorm_flamer": r"E:\SoundLibrary\sonniss\2018\x\Sonniss.com - GDC 2018 - Game Audio Bundle Part 5of8\Sonniss.com - GDC 2018 - Game Audio Bundle Part 5of8\SoundMorph - STEAMPUNK WEAPONS\Steampunk Weapons - Firestorm Flamer - set_1.wav",
    "torch_whoosh20": r"E:\SoundLibrary\sonniss\2018\x\Sonniss.com - GDC 2018 - Game Audio Bundle Part 5of8\Sonniss.com - GDC 2018 - Game Audio Bundle Part 5of8\Soundrangers - Whooshes And Transitions\torch_whoosh_20.wav",
    "whoosh_ball_crackle": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part9of14\SmartSoundFX – Medieval\WHOOSH Ball Crackle Small 02.wav",
    "expl_notail03": r"E:\SoundLibrary\sonniss\2017\x\Sonniss.com - GDC 2017 - Game Audio Bundle Part 4of9\Sonniss.com - GDC 2017 - Game Audio Bundle Part 4of9\Gamemaster Audio -  Explosion Sound Pack\explosion_large_no_tail_03.wav",
    "expl_real15": r"E:\SoundLibrary\sonniss\2024\x\Sonniss.com-GDC2024-GameAudioBundle1of9\DavidDumais - Explosion SFX Pack\EXPLReal_Medium Realistic Explosion 15_DDUMAIS_NONE.wav",
    "bz_expl_large005": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part2of14\Bluezone - Tank - Explosion Sound Effects\Bluezone_BC0271_explosion_outdoors_large_005.wav",
    "bz_expl_urban004": r"E:\SoundLibrary\sonniss\2023\x\Sonniss.com-GDC2023-GameAudioBundle2of14\BluezoneCorp - Detonation - Explosion\Bluezone_BC0277_explosion_urban_004_02.wav",
    "acid_sizzle02": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part1of14\Articulated Sounds - Magic Elements vol.2\CHEMICAL ACID Sizzle, Burn, Short 02.wav",
    "forge_sizzle": r"E:\SoundLibrary\sonniss\2015\x\sonniss\Eiravaein Works - Ilmarinen\Ilmarinen,blacksmith,forge,hotiron,water,squelch,sizzle,rough,popping.M.wav",

    # Sonniss Cinematic Impacts / Sub Drops / Booms
    "pole_upfront30": r"E:\SoundLibrary\sonniss\2023\x\Sonniss.com-GDC2023-GameAudioBundle7of14\Pole Position Production - The Cinematic Transformation Library\CINEMATIC - IMPACT - Hit - Upfront - 30 Warped Ripping Thundering Long Warbling tail.wav",
    "colossal_shaker_snap": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle2of5\Cinematic Sound Design - Colossal Impacts\Transition Frantic Shaker Snap.wav",
    "dark_epic_punch01": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part9of14\SmartSoundFX - Impacts, Hits & Whooshes\IMPACT DARK Epic Punch_01.wav",
    "bz_mod_boom003": r"E:\SoundLibrary\sonniss\2024\x\Sonniss.com-GDC2024-GameAudioBundle1of9\BluezoneCorp - Modern Cinematic Impact\Bluezone_BC0294_modern_cinematic_impact_boom_003.wav",
    "bz_mod_perc009": r"E:\SoundLibrary\sonniss\2024\x\Sonniss.com-GDC2024-GameAudioBundle1of9\BluezoneCorp - Modern Cinematic Impact\Bluezone_BC0294_modern_cinematic_impact_percussion_009.wav",
    "bz_destiny_imp011": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part2of14\Bluezone - Destiny - Cinematic Ambiences And Sound Effects\Bluezone_BC0267_cinematic_impact_011.wav",
    "bz_blackproj_imp013": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part2of14\Bluezone - Black Project - Mysterious Cinematic Samples\Bluezone_BC0262_black_project_cinematic_impact_013.wav",
    "trailer_boom040": r"E:\SoundLibrary\sonniss\2019\x\Part2\Sonniss.com - GDC 2019 - Game Audio Bundle Part 2of8\Federico Soler Fernández - Effective Trailer Booms\Boom 040.wav",
    "trailer_boom091": r"E:\SoundLibrary\sonniss\2019\x\Part2\Sonniss.com - GDC 2019 - Game Audio Bundle Part 2of8\Federico Soler Fernández - Effective Trailer Booms\Boom 091.wav",
    "low_boom3": r"E:\SoundLibrary\sonniss\2020\x\Sonniss.com - GDC 2020 - Game Audio Bundle Part1of14\344 Audio - Conspiracy Theory\Low Boom 3.wav",
    "bass_drop_fast16": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle1of5\344 Audio - Bass Drops & Downers Vol. 1\DSGNBass_Bass Drop & Downer Fast 16_344 Audio_Bass Drops & Downers.wav",
    "bass_drop_med15": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle1of5\344 Audio - Bass Drops & Downers Vol. 2\DSGNBass_Bass Drop & Downer Medium 15_344 Audio_Bass Drops & Downers Vol 2.wav",
    "bass_tone_downer": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle1of5\344 Audio - Bass Drops & Downers Vol. 3\DSGNBass_Tone Downer (Reverb)_344 Audio_Bass Drops and Downers Vol 3.wav",

    # Sonniss Shatter / Whip Crack
    "esm_ice_shatter03": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle2of5\Epic Stock Media - Tower Defense Game\ICEBrk_Skill Freeze Whoosh Break Impact Layered Movement Shatter 03_ESM_TDG.wav",
    "bz_glass_brk002": r"E:\SoundLibrary\sonniss\2023\x\Sonniss.com-GDC2023-GameAudioBundle2of14\BluezoneCorp - Broken Glass\Bluezone_BC0274_glass_impact_break_002.wav",
    "glass_pane005": r"E:\SoundLibrary\sonniss\2015\x\sonniss\Soundopolis - Glass Smash Full\Glass_Break_Pane_702T_Fienup_005.wav",
    "whip_snap05": r"E:\SoundLibrary\sonniss\2026\x\Sonniss.com-GDC2026-GameAudioBundle2of5\David Dumais Audio - Melee Weapons Sound Effects Pack 2\WEAPWhip_WHIP Snap Crack 05_DDUMAIS_MWP2.wav",

    # Native Instruments studio WAVs (STRICTLY layered inside composite designs, never raw)
    "ni_taiko_solid": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\Drums\Percussion\Taiko Solidified.wav",
    "ni_tom_warrior2": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\Drums\Tom\Tom Warrior 2.wav",
    "ni_timpani_neuron": r"E:\Native Instruments\Battery 4 Factory Library\Samples\Drums\Mallet Drum\Timpani Neuron.wav",
    "ni_imp_sintheti7": r"E:\Native Instruments\Battery 4 Factory Library\Samples\One Shots\Impact\Impact Sintheti 7.wav",
    "ni_atmos_pleiades": r"E:\Native Instruments\Prismatic Bliss Library\Samples\One Shots\Ambience\Atmos C Pleiades PRSM 1.wav",
    "ni_choir_exile1": r"E:\Native Instruments\Battery 4 Factory Library\Samples\One Shots\Vocal\Choir Exile 1.wav",
    "ni_choir_exile4": r"E:\Native Instruments\Battery 4 Factory Library\Samples\One Shots\Vocal\Choir Exile 4.wav",
    "ni_synth_knight": r"E:\Native Instruments\Elastic Thump Library\Samples\One Shots\Synth Note\Synth Abm Knight.wav",
    "ni_kick_tempered2": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\Drums\Kick\Kick Tempered 2.wav",
    "ni_kick_opasid2": r"E:\Native Instruments\Battery 4 Factory Library\Samples\Drums\Kick\Kick OpaSid 2.wav",
    "ni_kick_hitdown": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\Drums\Kick\Kick HitDown.wav",
    "ni_swell_computed": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\One Shots\Sweep & Swell\Swell Computed.wav",
    "ni_stab_copper2": r"E:\Native Instruments\Cavern Floor Library\Samples\One Shots\Stab & Hit\Stab Copper 2.wav",
    "ni_stab_weft": r"E:\Native Instruments\Cavern Floor Library\Samples\One Shots\Stab & Hit\Stab Weft.wav",
    "ni_strike_springed": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\One Shots\Strike\Strike Springed.wav",
    "ni_imp_bombanalog": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\One Shots\Impact\Impact BombAnalog.wav",
    "ni_expl_blossom": r"E:\Native Instruments\Opaline Drift Library\Samples\One Shots\Impact\Explosion Blossom.wav",
    "ni_sub_artcore": r"E:\Native Instruments\Halcyon Sky Library\Samples\One Shots\SFX\Sub Artcore.wav",
    "ni_amb_julissa": r"E:\Native Instruments\Deep Matter Library\Samples\One Shots\Ambience\Ambience Julissa 1.wav",
    "ni_zap_testground": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\One Shots\Zap\Zap TestGround.wav",
    "ni_drone_darko7": r"E:\Native Instruments\Maschine 2 Factory Library Library\Samples\One Shots\Drone\Drone Darko 7.wav",
    "ni_bass_marisa": r"E:\Native Instruments\Deep Matter Library\Samples\One Shots\Synth Note\Bass D Marisa.wav",
}

_AUDIO_CACHE: dict[tuple[str, float, float | None], np.ndarray] = {}


def db_to_lin(db: float) -> float:
    return 10.0 ** (db / 20.0)


def load_stereo(key: str, start: float = 0.0, end: float | None = None) -> np.ndarray:
    """Load WAV as (2, N) float32 at SR=48000."""
    cache_key = (key, start, end)
    if cache_key in _AUDIO_CACHE:
        return _AUDIO_CACHE[cache_key].copy()
    path = S[key]
    info = sf.info(path)
    a = max(0, int(round(start * info.samplerate)))
    b = min(info.frames, int(round(end * info.samplerate))) if end is not None else info.frames
    x, sr = sf.read(path, start=a, stop=b, dtype="float32", always_2d=True)
    if x.shape[1] == 1:
        x = np.concatenate([x, x], axis=1)
    else:
        x = x[:, :2]
    x = x.T
    if sr != SR:
        g = math.gcd(sr, SR)
        x = np.stack([
            resample_poly(x[0], SR // g, sr // g).astype(np.float32),
            resample_poly(x[1], SR // g, sr // g).astype(np.float32),
        ], axis=0)
    _AUDIO_CACHE[cache_key] = x
    return x.copy()


def varispeed(x: np.ndarray, semitones: float) -> np.ndarray:
    if abs(semitones) < 1e-4:
        return x
    ratio = 2.0 ** (semitones / 12.0)
    up = max(100, int(round(1000.0 / ratio)))
    down = 1000
    g = math.gcd(up, down)
    up //= g
    down //= g
    return np.stack([
        resample_poly(x[0], up, down).astype(np.float32),
        resample_poly(x[1], up, down).astype(np.float32),
    ], axis=0)


def apply_fades(x: np.ndarray, in_ms: float = 1.0, out_ms: float = 35.0) -> np.ndarray:
    y = x.copy()
    n = y.shape[1]
    n_in = min(n, max(1, int(SR * in_ms / 1000.0)))
    n_out = min(n, max(1, int(SR * out_ms / 1000.0)))
    if n_in > 1:
        y[:, :n_in] *= np.linspace(0.0, 1.0, n_in, dtype=np.float32)
    if n_out > 1:
        y[:, -n_out:] *= (np.linspace(1.0, 0.0, n_out, dtype=np.float32) ** 1.8)
    return y


def apply_width_pan(x: np.ndarray, width: float = 1.0, pan: float = 0.0) -> np.ndarray:
    mid = 0.5 * (x[0] + x[1])
    side = 0.5 * (x[0] - x[1]) * width
    l = mid + side
    r = mid - side
    if abs(pan) > 1e-4:
        angle = (pan + 1.0) * (math.pi / 4.0)
        l = l * math.cos(angle) * math.sqrt(2.0)
        r = r * math.sin(angle) * math.sqrt(2.0)
    return np.stack([l, r], axis=0).astype(np.float32)


def transient_punch(x: np.ndarray, attack_db: float = 5.0, sustain_db: float = -2.0, head_ms: float = 65.0) -> np.ndarray:
    """Shape the upfront transient window + dual-envelope attack punch cleanly without clipping."""
    n = x.shape[1]
    t = np.arange(n, dtype=np.float32) / SR
    # Smooth exponential transient emphasis right on the upfront beat (0..head_ms)
    head_s = head_ms / 1000.0
    head_boost = attack_db * np.exp(-t / max(0.012, head_s * 0.55))
    tail_shape = sustain_db * (1.0 - np.exp(-t / max(0.04, head_s * 1.4)))
    env_db = head_boost + tail_shape
    gain = (10.0 ** (env_db / 20.0)).astype(np.float32)
    return (x * gain[None, :]).astype(np.float32)


def harmonic_bass_exciter(x: np.ndarray, amount: float = 0.28, drive: float = 2.4) -> np.ndarray:
    """Generate warm 100-350 Hz harmonics from 40-160 Hz sub so small speakers feel heavy hits."""
    if amount <= 0.0:
        return x
    sos_sub = butter(3, [35.0 / (SR * 0.5), 165.0 / (SR * 0.5)], btype="bandpass", output="sos")
    sub = np.stack([sosfiltfilt(sos_sub, x[0]), sosfiltfilt(sos_sub, x[1])], axis=0)
    sat = np.tanh(sub * drive + 0.18 * (sub * drive) ** 2) / max(1.0, drive * 0.65)
    sos_harm = butter(3, [105.0 / (SR * 0.5), 380.0 / (SR * 0.5)], btype="bandpass", output="sos")
    harm = np.stack([sosfiltfilt(sos_harm, sat[0]), sosfiltfilt(sos_harm, sat[1])], axis=0)
    return (x + harm * amount).astype(np.float32)


def mono_sub_and_target_sm(x: np.ndarray, mono_hz: float = 110.0, target_sm_db: float = -4.5) -> np.ndarray:
    """Keep all bass < mono_hz dead-center mono and calibrate upper stereo width to a rich target S/M dB."""
    sos_lo = butter(4, mono_hz / (SR * 0.5), btype="low", output="sos")
    sos_hi = butter(4, mono_hz / (SR * 0.5), btype="high", output="sos")
    lo_m = 0.5 * (sosfiltfilt(sos_lo, x[0]) + sosfiltfilt(sos_lo, x[1]))

    hi_l = sosfiltfilt(sos_hi, x[0])
    hi_r = sosfiltfilt(sos_hi, x[1])
    hi_m = 0.5 * (hi_l + hi_r)
    hi_s = 0.5 * (hi_l - hi_r)

    # Measure current overall Mid & Side RMS; adjust hi_s scale smoothly (clamped 0.22..2.20)
    mid_all = lo_m + hi_m
    mid_rms = float(np.sqrt(np.mean(mid_all ** 2))) + 1e-9
    side_rms = float(np.sqrt(np.mean(hi_s ** 2))) + 1e-9
    want_side_rms = mid_rms * db_to_lin(target_sm_db)
    scale = float(np.clip(want_side_rms / side_rms, 0.22, 2.20))
    hi_s = hi_s * scale

    out_l = mid_all + hi_s
    out_r = mid_all - hi_s
    return np.stack([out_l, out_r], axis=0).astype(np.float32)


def build_layer(spec: dict) -> np.ndarray:
    x = load_stereo(spec["src"], spec.get("start", 0.0), spec.get("end"))
    if spec.get("snap"):
        mono = x.mean(axis=0)
        pk = int(np.argmax(np.abs(mono)))
        pre = int(SR * spec.get("snap_ms", 4.0) / 1000.0)
        x = x[:, max(0, pk - pre):]
    if spec.get("keep"):
        x = x[:, :int(SR * spec["keep"])]
    if spec.get("pitch"):
        x = varispeed(x, spec["pitch"])
    if spec.get("decay_ms"):
        hold = int(SR * spec.get("hold_ms", 0.0) / 1000.0)
        t = np.maximum(0.0, np.arange(x.shape[1], dtype=np.float32) - hold)
        env = np.exp(-t / (SR * spec["decay_ms"] / 1000.0)).astype(np.float32)
        x = x * env[None, :]
    fx = []
    if spec.get("hp"):
        fx.append(pedalboard.HighpassFilter(cutoff_frequency_hz=spec["hp"]))
    if spec.get("lp"):
        fx.append(pedalboard.LowpassFilter(cutoff_frequency_hz=spec["lp"]))
    if spec.get("peak_hz"):
        fx.append(pedalboard.PeakFilter(
            cutoff_frequency_hz=spec["peak_hz"],
            gain_db=spec.get("peak_db", 3.0),
            q=spec.get("peak_q", 1.2),
        ))
    if spec.get("drive_db"):
        fx.append(pedalboard.Distortion(drive_db=spec["drive_db"]))
    if spec.get("chorus"):
        fx.append(pedalboard.Chorus(rate_hz=1.4, depth=0.35, centre_delay_ms=7.0, feedback=0.18, mix=spec["chorus"]))
    if spec.get("phaser"):
        fx.append(pedalboard.Phaser(rate_hz=0.9, depth=0.55, centre_frequency_hz=900.0, feedback=0.35, mix=spec["phaser"]))
    if fx:
        x = pedalboard.Pedalboard(fx)(x, SR)
    x = apply_width_pan(x, spec.get("width", 1.0), spec.get("pan", 0.0))
    pk = float(np.abs(x).max())
    if pk > 1e-6:
        x = x / pk
    x = apply_fades(x, spec.get("fade_in_ms", 0.8), spec.get("fade_out_ms", 35.0))
    x = x * db_to_lin(spec.get("gain_db", 0.0))
    return x.astype(np.float32)


def measure_true_peak_db(x: np.ndarray, sr: int) -> float:
    up_l = resample_poly(x[0], 4, 1)
    up_r = resample_poly(x[1], 4, 1)
    tp = max(float(np.abs(up_l).max()), float(np.abs(up_r).max()), 1e-9)
    return 20.0 * math.log10(tp)


def measure_lufs(x: np.ndarray, sr: int) -> float:
    meter = pyln.Meter(sr, block_size=0.1)
    min_len = int(sr * 0.5)
    y = x.T
    if len(y) < min_len:
        y = np.concatenate([y, np.zeros((min_len - len(y), 2), dtype=np.float32)], axis=0)
    return float(meter.integrated_loudness(y))


def master_cue(cue: dict) -> tuple[np.ndarray, dict]:
    length = cue["length"]
    n_out = int(round(SR * length))
    hit_bus = np.zeros((2, n_out), dtype=np.float32)
    body_bus = np.zeros((2, n_out), dtype=np.float32)

    for layer in cue["layers"]:
        x = build_layer(layer)
        at = int(round(SR * layer.get("delay_ms", 0.0) / 1000.0))
        if at >= n_out:
            continue
        n = min(x.shape[1], n_out - at)
        if n > 0:
            if layer.get("bus", "body") == "hit":
                hit_bus[:, at:at + n] += x[:, :n]
            else:
                body_bus[:, at:at + n] += x[:, :n]

    # Process BODY bus: lush dimensional reverb + gentle body glue (never squashing the upfront hit!)
    body_fx = [
        pedalboard.HighpassFilter(cutoff_frequency_hz=32.0),
        pedalboard.Compressor(threshold_db=-16.0, ratio=2.4, attack_ms=18.0, release_ms=110.0),
    ]
    if cue.get("body_reverb"):
        rv = cue["body_reverb"]
        body_fx.append(pedalboard.Reverb(
            room_size=rv.get("room", 0.70),
            damping=rv.get("damp", 0.44),
            wet_level=rv.get("wet", 0.22),
            dry_level=0.88,
            width=1.0,
        ))
    body_bus = pedalboard.Pedalboard(body_fx)(body_bus, SR)

    # Process HIT bus: crisp upfront punch + harmonic bass weight (ZERO flat clipping!)
    hit_bus = harmonic_bass_exciter(hit_bus, amount=cue.get("bass_excite", 0.34), drive=cue.get("bass_drive", 2.4))
    hit_bus = pedalboard.Pedalboard([
        pedalboard.HighpassFilter(cutoff_frequency_hz=30.0),
        pedalboard.LowShelfFilter(cutoff_frequency_hz=115.0, gain_db=cue.get("hit_low_db", 2.2), q=0.75),
        pedalboard.HighShelfFilter(cutoff_frequency_hz=3200.0, gain_db=cue.get("hit_snap_db", 1.8), q=0.7),
    ])(hit_bus, SR)

    # Normalize hit_bus and body_bus relative to each other using explicit hit_vs_body_db
    hit_pk = float(np.abs(hit_bus).max()) + 1e-9
    body_pk = float(np.abs(body_bus).max()) + 1e-9
    hit_bus = hit_bus / hit_pk
    body_bus = body_bus / body_pk * db_to_lin(cue.get("body_rel_db", -5.5))

    mix = hit_bus + body_bus

    # Master tone polish + gentle dynamic transient shaping (preserving 13-15 dB crest!)
    mix = transient_punch(
        mix,
        attack_db=cue.get("attack_db", 4.5),
        sustain_db=cue.get("sustain_db", -2.2),
        head_ms=cue.get("head_ms", 65.0),
    )
    mix = pedalboard.Pedalboard([
        pedalboard.HighpassFilter(cutoff_frequency_hz=30.0),
        pedalboard.LowShelfFilter(cutoff_frequency_hz=110.0, gain_db=cue.get("low_shelf_db", 1.5), q=0.75),
        pedalboard.PeakFilter(cutoff_frequency_hz=cue.get("mid_hz", 1500.0), gain_db=cue.get("mid_db", 1.2), q=1.0),
        pedalboard.HighShelfFilter(cutoff_frequency_hz=5500.0, gain_db=cue.get("air_db", 1.4), q=0.7),
    ])(mix, SR)

    # Mono sub <110 Hz + calibrated cinematic stereo width (S/M -3.2 to -5.8 dB)
    mix = mono_sub_and_target_sm(mix, mono_hz=110.0, target_sm_db=cue.get("target_sm_db", -4.4))

    # Clean tail fade to silence (<= -65 dBFS)
    mix = apply_fades(mix, in_ms=cue.get("head_fade_ms", 0.6), out_ms=cue.get("tail_fade_ms", 190.0))

    # Exact Loudness + True-Peak calibration (NO brickwall mush: preserve real transient peak!)
    target_lufs = cue.get("target_lufs", -16.8)
    max_tp_db = cue.get("max_tp_db", -1.7)
    cur_lufs = measure_lufs(mix, SR)
    mix = mix * db_to_lin(target_lufs - cur_lufs)

    # If peak exceeds max_tp_db, apply transparent peak limiting ONLY on the top ~1-2.5 dB
    tp = measure_true_peak_db(mix, SR)
    if tp > max_tp_db:
        mix = pedalboard.Pedalboard([
            pedalboard.Limiter(threshold_db=max_tp_db - 0.1, release_ms=35.0)
        ])(mix, SR)
        # Re-check LUFS after transparent limiting
        cur_lufs2 = measure_lufs(mix, SR)
        if abs(target_lufs - cur_lufs2) > 0.25:
            mix = mix * db_to_lin(target_lufs - cur_lufs2)
        tp2 = measure_true_peak_db(mix, SR)
        if tp2 > max_tp_db:
            mix = mix * db_to_lin(max_tp_db - tp2)

    mix = mix - mix.mean(axis=1, keepdims=True)
    mix = apply_fades(mix, in_ms=0.4, out_ms=55.0)

    # Resample to 44.1 kHz stereo
    g = math.gcd(SR, OUT_SR)
    y44 = np.stack([
        resample_poly(mix[0], OUT_SR // g, SR // g).astype(np.float32),
        resample_poly(mix[1], OUT_SR // g, SR // g).astype(np.float32),
    ], axis=0)
    tp44 = measure_true_peak_db(y44, OUT_SR)
    if tp44 > -1.55:
        y44 = y44 * db_to_lin(-1.65 - tp44)

    # Full QC metrics
    lufs44 = measure_lufs(y44, OUT_SR)
    tp44 = measure_true_peak_db(y44, OUT_SR)
    atk_n = int(OUT_SR * 0.08)
    atk_tp = measure_true_peak_db(y44[:, :atk_n], OUT_SR)
    tail_n = int(OUT_SR * 0.03)
    tail_rms = float(np.sqrt(np.mean(y44[:, -tail_n:] ** 2)) + 1e-12)
    tail_db = 20.0 * math.log10(tail_rms)

    mid = 0.5 * (y44[0] + y44[1])
    side = 0.5 * (y44[0] - y44[1])
    sm_db = 20.0 * math.log10((float(np.sqrt(np.mean(side ** 2))) + 1e-9) / (float(np.sqrt(np.mean(mid ** 2))) + 1e-9))

    mono = y44.mean(axis=0)
    spec = np.abs(np.fft.rfft(mono * np.hanning(len(mono)))) ** 2
    freqs = np.fft.rfftfreq(len(mono), 1.0 / OUT_SR)
    tot = float(spec.sum()) + 1e-12
    sub_pct = float(spec[(freqs >= 40) & (freqs < 120)].sum()) / tot * 100.0
    harm_pct = float(spec[(freqs >= 100) & (freqs < 350)].sum()) / tot * 100.0
    mid_pct = float(spec[(freqs >= 350) & (freqs < 2500)].sum()) / tot * 100.0
    hi_pct = float(spec[freqs >= 2500].sum()) / tot * 100.0

    qc = {
        "name": cue["ogg"],
        "stage": cue["stage"],
        "seconds": round(y44.shape[1] / OUT_SR, 3),
        "lufs": round(lufs44, 2),
        "tp_db": round(tp44, 2),
        "atk80_tp_db": round(atk_tp, 2),
        "sm_db": round(sm_db, 2),
        "sub_pct": round(sub_pct, 1),
        "harm_pct": round(harm_pct, 1),
        "mid_pct": round(mid_pct, 1),
        "hi_pct": round(hi_pct, 1),
        "tail_db": round(tail_db, 1),
    }
    return y44, qc


CUES = [
    # ------------------------------------------------------------------ A. REACTION PROCS (STRONG UPFRONT BEAT 0.00-0.04s!)
    {
        "ogg": "JuiceClearcast.ogg",
        "stage": "01-Clearcasting-Proc.ogg",
        "length": 1.38,
        "target_lufs": -16.8,
        "max_tp_db": -1.8,
        "body_rel_db": -8.2,
        "attack_db": 8.0,
        "sustain_db": -3.2,
        "head_ms": 34.0,
        "bass_excite": 0.45,
        "bass_drive": 2.8,
        "hit_low_db": 4.2,
        "hit_snap_db": 2.8,
        "low_shelf_db": 2.8,
        "mid_hz": 1600.0,
        "mid_db": 0.8,
        "air_db": 1.8,
        "body_reverb": {"room": 0.72, "damp": 0.40, "wet": 0.22},
        "target_sm_db": -4.0,
        "tail_fade_ms": 260.0,
        "layers": [
            # HIT BUS (0.00-0.04s): commanding sub-drum arcane beat + Taiko chest thump + crystalline reality snap
            {"bus": "hit", "src": "bz_mod_perc009", "start": 0.0, "end": 0.60, "hp": 34, "lp": 2400, "decay_ms": 260, "gain_db": 3.5, "width": 0.4},
            {"bus": "hit", "src": "bz_mod_boom003", "start": 0.0, "end": 0.85, "hp": 34, "lp": 320, "decay_ms": 290, "gain_db": 2.0, "width": 0.2},
            {"bus": "hit", "src": "ni_taiko_solid", "start": 0.0, "end": 0.60, "pitch": 1.0, "hp": 42, "lp": 3000, "decay_ms": 220, "gain_db": 1.5, "width": 0.4},
            {"bus": "hit", "src": "ni_imp_sintheti7", "start": 0.0, "end": 0.30, "hp": 1100, "decay_ms": 95, "gain_db": -1.5, "width": 1.1},
            # BODY BUS: blossoming twisting astral energy, warped harmonic shimmer & magical air
            {"bus": "body", "src": "arcane_doppler", "start": 0.045, "end": 1.15, "hp": 90, "decay_ms": 580, "gain_db": 0.5, "delay_ms": 14, "width": 1.1, "phaser": 0.24},
            {"bus": "body", "src": "magic_trans03", "start": 0.40, "end": 1.72, "pitch": 1.0, "hp": 220, "decay_ms": 620, "gain_db": -3.5, "delay_ms": 24, "width": 0.85, "chorus": 0.22},
            {"bus": "body", "src": "ice_buff", "start": 0.005, "end": 1.25, "hp": 1100, "decay_ms": 540, "gain_db": -3.0, "delay_ms": 20, "width": 1.2},
            {"bus": "body", "src": "ni_atmos_pleiades", "start": 0.0, "end": 1.35, "hp": 500, "decay_ms": 650, "gain_db": -9.5, "delay_ms": 40, "fade_in_ms": 40, "width": 1.2},
            {"bus": "body", "src": "ni_choir_exile1", "start": 0.02, "end": 1.35, "hp": 320, "lp": 4200, "decay_ms": 650, "gain_db": -10.0, "delay_ms": 48, "fade_in_ms": 55, "width": 1.2},
        ],
    },
    {
        "ogg": "JuiceMissileBarrage.ogg",
        "stage": "02-Missile-Barrage-Proc.ogg",
        "length": 1.20,
        "target_lufs": -16.6,
        "max_tp_db": -1.7,
        "body_rel_db": -9.4,
        "attack_db": 11.4,
        "sustain_db": -3.4,
        "head_ms": 22.0,
        "bass_excite": 0.44,
        "bass_drive": 2.8,
        "hit_low_db": 4.0,
        "hit_snap_db": 3.0,
        "low_shelf_db": 2.6,
        "mid_hz": 2200.0,
        "mid_db": 1.4,
        "air_db": 2.0,
        "body_reverb": {"room": 0.60, "damp": 0.38, "wet": 0.18},
        "target_sm_db": -4.0,
        "tail_fade_ms": 210.0,
        "layers": [
            # HIT BUS: electrifying upfront arcane-kinetic slap-beat + weighted sub thump
            {"bus": "hit", "src": "bz_destiny_imp011", "start": 0.0, "end": 0.55, "hp": 36, "lp": 4200, "decay_ms": 220, "gain_db": 3.0, "width": 0.6},
            {"bus": "hit", "src": "ni_kick_tempered2", "start": 0.0, "end": 0.50, "hp": 38, "lp": 950, "decay_ms": 210, "gain_db": 3.0, "width": 0.2},
            {"bus": "hit", "src": "ni_kick_opasid2", "start": 0.0, "end": 0.55, "hp": 36, "lp": 240, "decay_ms": 260, "gain_db": 2.0, "width": 0.2},
            {"bus": "hit", "src": "plasma_pulse05", "start": 0.022, "end": 0.50, "hp": 280, "decay_ms": 140, "gain_db": 0.5, "width": 1.1, "drive_db": 2.5},
            # BODY BUS: surging rapid-fire arcane plasma charge-whistle + violet vortex
            {"bus": "body", "src": "cannon_plasma10", "start": 0.008, "end": 1.15, "pitch": 2.5, "hp": 300, "decay_ms": 500, "gain_db": -0.5, "delay_ms": 16, "width": 1.25, "phaser": 0.28},
            {"bus": "body", "src": "elec_short08", "start": 0.04, "end": 1.20, "hp": 380, "decay_ms": 520, "gain_db": -1.5, "delay_ms": 22, "width": 1.3},
            {"bus": "body", "src": "inmotion_arc15", "start": 0.0, "end": 1.04, "hp": 1400, "decay_ms": 480, "gain_db": -4.0, "delay_ms": 40, "width": 1.35},
            {"bus": "body", "src": "ni_swell_computed", "start": 0.68, "end": 1.75, "pitch": 4.0, "hp": 450, "decay_ms": 540, "gain_db": -7.5, "delay_ms": 32, "fade_in_ms": 35, "width": 1.35},
        ],
    },
    {
        "ogg": "JuiceFastPyro.ogg",
        "stage": "03-Fast-Pyroblast-Proc.ogg",
        "length": 1.28,
        "target_lufs": -16.5,
        "max_tp_db": -1.7,
        "body_rel_db": -8.2,
        "attack_db": 8.6,
        "sustain_db": -3.2,
        "head_ms": 34.0,
        "bass_excite": 0.42,
        "bass_drive": 2.7,
        "hit_low_db": 3.0,
        "hit_snap_db": 3.0,
        "low_shelf_db": 1.8,
        "mid_hz": 1250.0,
        "mid_db": 1.6,
        "air_db": 2.2,
        "body_reverb": {"room": 0.56, "damp": 0.48, "wet": 0.16},
        "target_sm_db": -5.2,
        "tail_fade_ms": 230.0,
        "layers": [
            # HIT BUS: explosive upfront molten-ignition punch-beat
            {"bus": "hit", "src": "bz_expl_large005", "start": 0.0, "end": 0.55, "hp": 35, "lp": 4200, "decay_ms": 165, "gain_db": 2.5, "width": 0.75},
            {"bus": "hit", "src": "ni_kick_opasid2", "start": 0.0, "end": 0.45, "hp": 38, "lp": 280, "decay_ms": 140, "gain_db": 2.0, "width": 0.2},
            {"bus": "hit", "src": "dark_epic_punch01", "start": 0.525, "end": 1.25, "hp": 45, "lp": 2800, "decay_ms": 180, "gain_db": 1.0, "width": 0.85},
            # BODY BUS: roaring pressurized furnace flare + crackling solar ember vortex
            {"bus": "body", "src": "esm_fire_growl03", "start": 0.60, "end": 1.85, "hp": 80, "decay_ms": 540, "gain_db": 0.5, "delay_ms": 20, "width": 1.25, "drive_db": 3.0},
            {"bus": "body", "src": "firestorm_flamer", "start": 1.12, "end": 2.35, "hp": 140, "decay_ms": 540, "gain_db": -1.0, "delay_ms": 28, "width": 1.3},
            {"bus": "body", "src": "acid_sizzle02", "start": 0.08, "end": 1.30, "hp": 2000, "decay_ms": 580, "gain_db": -3.5, "delay_ms": 32, "width": 1.35},
            {"bus": "body", "src": "ni_stab_copper2", "start": 0.0, "end": 1.20, "pitch": 2.0, "hp": 500, "decay_ms": 520, "gain_db": -8.0, "delay_ms": 20, "width": 1.35},
        ],
    },
    {
        "ogg": "JuicePom.ogg",
        "stage": "04-Presence-of-Mind-Ready.ogg",
        "length": 1.08,
        "target_lufs": -16.9,
        "max_tp_db": -1.8,
        "body_rel_db": -6.2,
        "attack_db": 5.5,
        "sustain_db": -2.4,
        "head_ms": 48.0,
        "bass_excite": 0.36,
        "hit_low_db": 2.6,
        "hit_snap_db": 2.5,
        "low_shelf_db": 1.8,
        "mid_hz": 1800.0,
        "mid_db": 1.5,
        "air_db": 2.0,
        "body_reverb": {"room": 0.68, "damp": 0.42, "wet": 0.20},
        "target_sm_db": -4.0,
        "tail_fade_ms": 195.0,
        "layers": [
            # HIT BUS: commanding upfront reality-snap / temporal freeze-crack
            {"bus": "hit", "src": "wap_scifi_hit3", "start": 0.014, "end": 0.60, "hp": 35, "decay_ms": 185, "gain_db": 2.2, "width": 0.7},
            {"bus": "hit", "src": "whip_snap05", "start": 0.560, "end": 0.92, "hp": 650, "decay_ms": 100, "gain_db": 1.5, "width": 1.15},
            {"bus": "hit", "src": "colossal_shaker_snap", "start": 0.455, "end": 1.00, "hp": 500, "decay_ms": 150, "gain_db": -1.5, "width": 1.25},
            {"bus": "hit", "src": "ni_strike_springed", "start": 0.0, "end": 0.35, "hp": 45, "lp": 550, "decay_ms": 115, "gain_db": 0.5, "width": 0.2},
            # BODY BUS: taut, weighty warped arcane resonance tail (clean, glitch-free decay)
            {"bus": "body", "src": "esm_elec_imp01", "start": 0.055, "end": 0.62, "hp": 140, "decay_ms": 240, "fade_out_ms": 140, "gain_db": -1.5, "delay_ms": 18, "width": 1.3, "phaser": 0.25},
            {"bus": "body", "src": "ni_stab_weft", "start": 0.0, "end": 1.05, "hp": 70, "decay_ms": 500, "gain_db": -1.2, "delay_ms": 14, "width": 1.25},
            {"bus": "body", "src": "glass_rev04", "start": 0.80, "end": 1.65, "hp": 1800, "decay_ms": 480, "gain_db": -5.5, "delay_ms": 28, "width": 1.4},
        ],
    },

    # ------------------------------------------------------------------ B. SIGNATURE BURST & HEAVY COMBAT PAYOFFS
    {
        "ogg": "JuiceArcanePower.ogg",
        "stage": "05-Arcane-Power-Burst.ogg",
        "length": 1.52,
        "target_lufs": -16.2,
        "max_tp_db": -1.6,
        "body_rel_db": -8.2,
        "attack_db": 8.6,
        "sustain_db": -3.0,
        "head_ms": 38.0,
        "bass_excite": 0.46,
        "bass_drive": 2.8,
        "hit_low_db": 3.4,
        "hit_snap_db": 3.2,
        "low_shelf_db": 2.2,
        "mid_hz": 1400.0,
        "mid_db": 1.6,
        "air_db": 2.4,
        "body_reverb": {"room": 0.80, "damp": 0.38, "wet": 0.24},
        "target_sm_db": -4.0,
        "tail_fade_ms": 280.0,
        "layers": [
            # HIT BUS: colossal gravity-warping arcane shock-drop (40-100 Hz slam + ripping thunder!)
            {"bus": "hit", "src": "bz_mod_boom003", "start": 0.0, "end": 1.20, "hp": 32, "lp": 1100, "decay_ms": 340, "gain_db": 2.5, "width": 0.5},
            {"bus": "hit", "src": "pole_upfront30", "start": 0.275, "end": 1.75, "hp": 38, "decay_ms": 380, "gain_db": 2.0, "width": 1.05},
            {"bus": "hit", "src": "ni_imp_bombanalog", "start": 0.0, "end": 0.85, "hp": 35, "lp": 420, "decay_ms": 250, "gain_db": 0.5, "width": 0.3},
            {"bus": "hit", "src": "bass_drop_med15", "start": 0.0, "end": 1.35, "hp": 32, "lp": 320, "decay_ms": 420, "gain_db": -0.5, "width": 0.2},
            # BODY BUS: roaring cathedral-wide eldritch vortex & dark arcane overtones
            {"bus": "body", "src": "elec_surge04", "start": 0.23, "end": 1.65, "hp": 220, "decay_ms": 620, "gain_db": 0.5, "delay_ms": 22, "width": 1.35, "drive_db": 2.5},
            {"bus": "body", "src": "elec_spell2", "start": 1.12, "end": 2.55, "hp": 320, "decay_ms": 650, "gain_db": -0.5, "delay_ms": 34, "width": 1.4, "phaser": 0.30},
            {"bus": "body", "src": "arcane_doppler", "start": 0.95, "end": 2.35, "pitch": -2.0, "hp": 180, "decay_ms": 680, "gain_db": -2.0, "delay_ms": 45, "width": 1.35},
            {"bus": "body", "src": "inmotion_arc15", "start": 0.0, "end": 1.04, "hp": 1800, "decay_ms": 580, "gain_db": -3.5, "delay_ms": 40, "width": 1.45},
            {"bus": "body", "src": "ni_choir_exile4", "start": 0.03, "end": 1.50, "hp": 280, "lp": 4500, "decay_ms": 720, "gain_db": -7.0, "delay_ms": 55, "fade_in_ms": 60, "width": 1.45},
            {"bus": "body", "src": "ni_synth_knight", "start": 0.0, "end": 1.45, "hp": 160, "lp": 3200, "decay_ms": 680, "gain_db": -8.0, "delay_ms": 38, "fade_in_ms": 45, "width": 1.4},
        ],
    },
    {
        "ogg": "JuiceCrit1.ogg",
        "stage": "06-Fire-Crit-Take1.ogg",
        "length": 0.88,
        "target_lufs": -16.6,
        "max_tp_db": -1.7,
        "body_rel_db": -7.2,
        "attack_db": 6.6,
        "sustain_db": -3.0,
        "head_ms": 40.0,
        "bass_excite": 0.42,
        "bass_drive": 2.7,
        "hit_low_db": 3.0,
        "hit_snap_db": 2.4,
        "low_shelf_db": 2.0,
        "mid_hz": 1150.0,
        "mid_db": 1.5,
        "air_db": 1.8,
        "body_reverb": {"room": 0.50, "damp": 0.50, "wet": 0.14},
        "target_sm_db": -4.5,
        "tail_fade_ms": 170.0,
        "layers": [
            {"bus": "hit", "src": "expl_notail03", "start": 0.064, "end": 0.88, "hp": 35, "decay_ms": 195, "gain_db": 2.4, "width": 0.75},
            {"bus": "hit", "src": "expl_real15", "start": 0.078, "end": 0.88, "hp": 45, "decay_ms": 210, "gain_db": 1.2, "width": 0.95},
            {"bus": "hit", "src": "ni_expl_blossom", "start": 0.130, "end": 0.65, "hp": 35, "lp": 420, "decay_ms": 155, "gain_db": 0.5, "width": 0.3},
            {"bus": "body", "src": "whoosh_ball_crackle", "start": 0.48, "end": 1.32, "hp": 200, "decay_ms": 380, "gain_db": 0.0, "delay_ms": 18, "width": 1.3, "drive_db": 3.0},
            {"bus": "body", "src": "forge_sizzle", "start": 0.08, "end": 0.92, "hp": 2200, "decay_ms": 400, "gain_db": -3.5, "delay_ms": 24, "width": 1.2, "pan": 0.18},
            {"bus": "body", "src": "acid_sizzle02", "start": 0.25, "end": 1.10, "hp": 2600, "decay_ms": 400, "gain_db": -4.5, "delay_ms": 28, "width": 1.35, "pan": -0.18},
        ],
    },
    {
        "ogg": "JuiceCrit2.ogg",
        "stage": "07-Fire-Crit-Take2.ogg",
        "length": 0.90,
        "target_lufs": -16.6,
        "max_tp_db": -1.7,
        "body_rel_db": -8.2,
        "attack_db": 8.4,
        "sustain_db": -3.2,
        "head_ms": 34.0,
        "bass_excite": 0.42,
        "bass_drive": 2.7,
        "hit_low_db": 3.0,
        "hit_snap_db": 2.8,
        "low_shelf_db": 2.0,
        "mid_hz": 1300.0,
        "mid_db": 1.5,
        "air_db": 1.8,
        "body_reverb": {"room": 0.52, "damp": 0.48, "wet": 0.14},
        "target_sm_db": -4.5,
        "tail_fade_ms": 175.0,
        "layers": [
            {"bus": "hit", "src": "bz_expl_urban004", "start": 0.032, "end": 0.90, "hp": 35, "decay_ms": 205, "gain_db": 2.5, "width": 0.85},
            {"bus": "hit", "src": "ni_tom_warrior2", "start": 0.0, "end": 0.50, "pitch": -3.0, "hp": 38, "lp": 480, "decay_ms": 145, "gain_db": 2.0, "width": 0.3},
            {"bus": "body", "src": "fire_dragontrap", "start": 0.56, "end": 1.45, "pitch": 1.0, "hp": 90, "decay_ms": 380, "gain_db": 0.5, "delay_ms": 16, "width": 1.3, "drive_db": 2.5},
            {"bus": "body", "src": "bz_fire_whoosh003", "start": 0.66, "end": 1.52, "pitch": 2.0, "hp": 180, "decay_ms": 380, "gain_db": -1.5, "delay_ms": 24, "width": 1.3},
            {"bus": "body", "src": "acid_sizzle02", "start": 0.12, "end": 0.98, "hp": 2200, "decay_ms": 400, "gain_db": -3.5, "delay_ms": 28, "width": 1.35},
        ],
    },
    {
        "ogg": "JuiceFireRelease1.ogg",
        "stage": "08-Fire-Cast-Release-Take1.ogg",
        "length": 0.78,
        "target_lufs": -17.0,
        "max_tp_db": -1.8,
        "body_rel_db": -7.4,
        "attack_db": 8.0,
        "sustain_db": -3.0,
        "head_ms": 38.0,
        "bass_excite": 0.36,
        "hit_low_db": 2.6,
        "hit_snap_db": 2.6,
        "low_shelf_db": 1.6,
        "mid_hz": 1000.0,
        "mid_db": 1.4,
        "air_db": 1.8,
        "body_reverb": {"room": 0.44, "damp": 0.54, "wet": 0.12},
        "target_sm_db": -4.6,
        "tail_fade_ms": 160.0,
        "layers": [
            {"bus": "hit", "src": "ni_kick_hitdown", "start": 0.0, "end": 0.32, "hp": 40, "lp": 280, "decay_ms": 120, "gain_db": 2.0, "delay_ms": 8, "width": 0.2},
            {"bus": "hit", "src": "torch_whoosh20", "start": 0.28, "end": 0.85, "hp": 140, "decay_ms": 195, "gain_db": 2.0, "width": 1.05},
            {"bus": "body", "src": "bz_fire_whoosh003", "start": 0.50, "end": 1.28, "hp": 65, "decay_ms": 340, "gain_db": 1.5, "width": 1.25, "drive_db": 2.2},
            {"bus": "body", "src": "esm_fire_growl03", "start": 0.68, "end": 1.44, "hp": 55, "lp": 1800, "decay_ms": 340, "gain_db": 0.0, "delay_ms": 10, "width": 1.15},
            {"bus": "body", "src": "forge_sizzle", "start": 0.05, "end": 0.75, "hp": 2500, "decay_ms": 320, "gain_db": -5.0, "delay_ms": 30, "width": 1.3},
        ],
    },
    {
        "ogg": "JuiceFireRelease2.ogg",
        "stage": "09-Fire-Cast-Release-Take2.ogg",
        "length": 0.80,
        "target_lufs": -17.0,
        "max_tp_db": -1.8,
        "body_rel_db": -7.8,
        "attack_db": 8.4,
        "sustain_db": -3.2,
        "head_ms": 36.0,
        "bass_excite": 0.38,
        "hit_low_db": 2.8,
        "hit_snap_db": 2.6,
        "low_shelf_db": 1.8,
        "mid_hz": 1200.0,
        "mid_db": 1.4,
        "air_db": 1.8,
        "body_reverb": {"room": 0.45, "damp": 0.54, "wet": 0.12},
        "target_sm_db": -4.6,
        "tail_fade_ms": 165.0,
        "layers": [
            {"bus": "hit", "src": "ni_sub_artcore", "start": 0.0, "end": 0.35, "hp": 40, "lp": 240, "decay_ms": 130, "gain_db": 2.2, "delay_ms": 6, "width": 0.2},
            {"bus": "hit", "src": "whoosh_ball_crackle", "start": 0.44, "end": 1.10, "pitch": 1.0, "hp": 180, "decay_ms": 195, "gain_db": 2.0, "width": 1.05},
            {"bus": "body", "src": "firestorm_flamer", "start": 1.16, "end": 1.96, "pitch": 1.5, "hp": 70, "decay_ms": 340, "gain_db": 1.5, "width": 1.2, "drive_db": 2.2},
            {"bus": "body", "src": "wap_spell_whoosh", "start": 0.34, "end": 1.12, "hp": 80, "lp": 2600, "decay_ms": 340, "gain_db": -1.0, "delay_ms": 12, "width": 1.2},
            {"bus": "body", "src": "acid_sizzle02", "start": 0.18, "end": 0.90, "hp": 2500, "decay_ms": 330, "gain_db": -4.5, "delay_ms": 28, "width": 1.35},
        ],
    },
    {
        "ogg": "JuiceKill1.ogg",
        "stage": "10-Killing-Blow-Take1.ogg",
        "length": 1.14,
        "target_lufs": -16.4,
        "max_tp_db": -1.6,
        "body_rel_db": -7.0,
        "attack_db": 6.6,
        "sustain_db": -2.8,
        "head_ms": 48.0,
        "bass_excite": 0.44,
        "bass_drive": 2.7,
        "hit_low_db": 3.0,
        "hit_snap_db": 2.4,
        "low_shelf_db": 2.2,
        "mid_hz": 1050.0,
        "mid_db": 1.5,
        "air_db": 1.8,
        "body_reverb": {"room": 0.74, "damp": 0.44, "wet": 0.22},
        "target_sm_db": -4.4,
        "tail_fade_ms": 230.0,
        "layers": [
            {"bus": "hit", "src": "trailer_boom040", "start": 0.105, "end": 1.15, "hp": 32, "decay_ms": 310, "gain_db": 2.5, "width": 0.5},
            {"bus": "hit", "src": "ni_timpani_neuron", "start": 0.0, "end": 0.75, "hp": 38, "lp": 950, "decay_ms": 200, "gain_db": 1.5, "width": 0.4},
            {"bus": "hit", "src": "bz_blackproj_imp013", "start": 0.0, "end": 0.95, "hp": 60, "decay_ms": 240, "gain_db": 1.5, "width": 1.0},
            {"bus": "body", "src": "heavy_magic_expl", "start": 0.305, "end": 1.45, "hp": 55, "decay_ms": 480, "gain_db": 1.0, "delay_ms": 14, "width": 1.25},
            {"bus": "body", "src": "dark_energy_atk", "start": 0.06, "end": 1.20, "hp": 220, "decay_ms": 500, "gain_db": -1.5, "delay_ms": 26, "width": 1.35},
            {"bus": "body", "src": "forge_sizzle", "start": 0.10, "end": 1.05, "hp": 2600, "decay_ms": 480, "gain_db": -5.5, "delay_ms": 35, "width": 1.3},
        ],
    },
    {
        "ogg": "JuiceKill2.ogg",
        "stage": "11-Killing-Blow-Take2.ogg",
        "length": 1.16,
        "target_lufs": -16.4,
        "max_tp_db": -1.6,
        "body_rel_db": -8.2,
        "attack_db": 8.4,
        "sustain_db": -3.2,
        "head_ms": 36.0,
        "bass_excite": 0.44,
        "bass_drive": 2.7,
        "hit_low_db": 3.0,
        "hit_snap_db": 2.8,
        "low_shelf_db": 2.2,
        "mid_hz": 1200.0,
        "mid_db": 1.5,
        "air_db": 1.8,
        "body_reverb": {"room": 0.74, "damp": 0.44, "wet": 0.22},
        "target_sm_db": -4.8,
        "tail_fade_ms": 235.0,
        "layers": [
            {"bus": "hit", "src": "trailer_boom091", "start": 0.118, "end": 1.20, "hp": 32, "decay_ms": 320, "gain_db": 2.5, "width": 0.5},
            {"bus": "hit", "src": "ni_taiko_solid", "start": 0.0, "end": 0.70, "pitch": -3.0, "hp": 38, "lp": 950, "decay_ms": 195, "gain_db": 2.0, "width": 0.4},
            {"bus": "hit", "src": "weapon_plasma04", "start": 0.0, "end": 0.90, "hp": 80, "decay_ms": 220, "gain_db": 1.0, "width": 1.05},
            {"bus": "body", "src": "magic_expl19", "start": 0.045, "end": 1.14, "hp": 55, "decay_ms": 480, "gain_db": 1.0, "delay_ms": 14, "width": 1.25},
            {"bus": "body", "src": "ni_amb_julissa", "start": 0.10, "end": 1.22, "hp": 350, "decay_ms": 540, "gain_db": -6.5, "delay_ms": 42, "fade_in_ms": 48, "width": 1.4},
            {"bus": "body", "src": "acid_sizzle02", "start": 0.12, "end": 1.10, "hp": 2600, "decay_ms": 480, "gain_db": -5.5, "delay_ms": 35, "width": 1.35},
        ],
    },
    {
        "ogg": "JuiceInterrupt.ogg",
        "stage": "12-Cast-Interrupt-Shatter.ogg",
        "length": 0.82,
        "target_lufs": -16.8,
        "max_tp_db": -1.7,
        "body_rel_db": -6.4,
        "attack_db": 5.8,
        "sustain_db": -2.6,
        "head_ms": 44.0,
        "bass_excite": 0.44,
        "bass_drive": 2.7,
        "hit_low_db": 4.2,
        "hit_snap_db": 2.4,
        "low_shelf_db": 2.6,
        "mid_hz": 2500.0,
        "mid_db": 1.4,
        "air_db": 1.8,
        "body_reverb": {"room": 0.58, "damp": 0.40, "wet": 0.16},
        "target_sm_db": -4.2,
        "tail_fade_ms": 165.0,
        "layers": [
            {"bus": "hit", "src": "bz_glass_brk002", "start": 0.0, "end": 0.72, "hp": 280, "decay_ms": 210, "gain_db": 1.0, "width": 1.05},
            {"bus": "hit", "src": "bass_drop_fast16", "start": 1.28, "end": 1.98, "hp": 35, "lp": 650, "decay_ms": 260, "gain_db": 3.8, "width": 0.2},
            {"bus": "hit", "src": "ni_kick_tempered2", "start": 0.0, "end": 0.42, "hp": 38, "lp": 320, "decay_ms": 190, "gain_db": 3.0, "width": 0.2},
            {"bus": "body", "src": "glass_pane005", "start": 0.0, "end": 0.82, "hp": 450, "decay_ms": 340, "gain_db": 0.5, "delay_ms": 8, "width": 1.3},
            {"bus": "body", "src": "esm_ice_shatter03", "start": 0.40, "end": 1.22, "hp": 120, "decay_ms": 360, "gain_db": 0.8, "width": 1.25},
            {"bus": "body", "src": "ni_zap_testground", "start": 0.0, "end": 0.65, "hp": 250, "decay_ms": 200, "gain_db": -1.5, "delay_ms": 10, "width": 1.25},
        ],
    },
    {
        "ogg": "JuiceLowMana.ogg",
        "stage": "13-Low-Mana-Warning.ogg",
        "length": 1.15,
        "target_lufs": -17.4,
        "max_tp_db": -2.0,
        "body_rel_db": -5.0,
        "attack_db": 4.0,
        "sustain_db": -2.0,
        "head_ms": 70.0,
        "bass_excite": 0.42,
        "hit_low_db": 2.6,
        "hit_snap_db": 1.0,
        "low_shelf_db": 2.4,
        "mid_hz": 750.0,
        "mid_db": 1.6,
        "air_db": 0.6,
        "body_reverb": {"room": 0.78, "damp": 0.50, "wet": 0.24},
        "target_sm_db": -4.4,
        "tail_fade_ms": 240.0,
        "layers": [
            {"bus": "hit", "src": "low_boom3", "start": 0.012, "end": 1.15, "hp": 32, "lp": 320, "decay_ms": 380, "gain_db": 2.2, "width": 0.2},
            {"bus": "hit", "src": "ni_drone_darko7", "start": 0.015, "end": 1.05, "hp": 40, "lp": 480, "decay_ms": 320, "gain_db": 0.5, "width": 0.6},
            {"bus": "body", "src": "bass_tone_downer", "start": 1.18, "end": 2.33, "hp": 35, "lp": 950, "decay_ms": 460, "gain_db": 0.5, "width": 1.15},
            {"bus": "body", "src": "dark_lifetap", "start": 0.08, "end": 1.22, "pitch": -4.0, "hp": 200, "lp": 4200, "decay_ms": 500, "gain_db": -1.0, "delay_ms": 15, "width": 1.35, "phaser": 0.25},
            {"bus": "body", "src": "glass_dark_thrill", "start": 0.25, "end": 1.38, "pitch": -3.0, "hp": 320, "lp": 3500, "decay_ms": 520, "gain_db": -2.5, "delay_ms": 25, "fade_in_ms": 30, "width": 1.4},
            {"bus": "body", "src": "ni_bass_marisa", "start": 0.008, "end": 0.95, "hp": 38, "lp": 320, "decay_ms": 340, "gain_db": -3.5, "delay_ms": 120, "width": 0.3},
        ],
    },
]


def encode_ogg(wav_path: Path, ogg_path: Path) -> None:
    cmd = [
        "ffmpeg", "-y", "-v", "error",
        "-i", str(wav_path),
        "-c:a", "libvorbis", "-q:a", "6",
        "-ar", str(OUT_SR), "-ac", "2",
        str(ogg_path),
    ]
    subprocess.run(cmd, check=True)


def main() -> None:
    WAV_DIR.mkdir(parents=True, exist_ok=True)
    STAGED_DIR.mkdir(parents=True, exist_ok=True)
    MEDIA_DIR.mkdir(parents=True, exist_ok=True)

    missing = [k for k, v in S.items() if not Path(v).exists()]
    if missing:
        raise FileNotFoundError(f"Missing sound sources: {missing}")

    report = []
    total_bytes = 0
    print(f"{'FILE':26} {'LEN':>5} {'KB':>5} {'LUFS':>6} {'TP':>6} {'ATK80':>6} {'S/M':>6} | {'SUB%':>5} {'HARM%':>5} {'MID%':>5} {'HI%':>5} | {'TAIL':>6}")
    print("-" * 108)

    for cue in CUES:
        y44, qc = master_cue(cue)
        wav_path = WAV_DIR / f"{Path(cue['stage']).stem}.wav"
        ogg_path = MEDIA_DIR / cue["ogg"]
        staged_ogg = STAGED_DIR / cue["stage"]

        sf.write(str(wav_path), y44.T, OUT_SR, subtype="PCM_16")
        encode_ogg(wav_path, ogg_path)
        shutil.copy2(ogg_path, staged_ogg)

        sz = ogg_path.stat().st_size
        total_bytes += sz
        qc["bytes"] = sz
        qc["kb"] = round(sz / 1024.0, 1)
        report.append(qc)

        print(
            f"{qc['name']:26} {qc['seconds']:5.2f} {qc['kb']:5.1f} {qc['lufs']:6.2f} {qc['tp_db']:6.2f} "
            f"{qc['atk80_tp_db']:6.2f} {qc['sm_db']:6.2f} | {qc['sub_pct']:5.1f} {qc['harm_pct']:5.1f} "
            f"{qc['mid_pct']:5.1f} {qc['hi_pct']:5.1f} | {qc['tail_db']:6.1f}"
        )

    print("-" * 108)
    print(f"Built {len(CUES)} stereo 44.1 kHz OGGs -> {total_bytes / 1024.0:.1f} KB total")
    (SCRATCH_DIR / "qc_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
