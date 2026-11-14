"""Expand the drone's quantized attributes with the existing GLB converter."""
from pathlib import Path
import runpy

directory = Path(__file__).resolve().parent
convert = runpy.run_path(str(directory.parent / 'technical_pickup' / 'dequantize.py'))['convert']
convert(directory / 'original.glb.source', directory / 'quadcopter.glb')
