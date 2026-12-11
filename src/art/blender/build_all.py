"""Build every hero asset, each in a fresh Blender process.
    blender -b --factory-startup -P src/art/blender/build_all.py      (or: python build_all.py)
"""
import glob, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPTS = ["golden_banana.py", "grapple_ring.py", "portal_arch.py", "cloud_pad.py", "crystal_cluster.py",
           "island_underside.py", "pet_eggs.py", "trampoline.py", "hanging_lantern.py", "fungi_cluster.py",
           "windmill_rotor.py", "cliff_skirt.py",
           "cloud_bank.py", "skyline_isle.py", "round_tree.py", "cypress.py", "banana_palm.py", "window_shuttered.py", "arch_ring.py"]

try:
    import bpy
    BLENDER = bpy.app.binary_path
except ImportError:
    BLENDER = os.environ.get("BLENDER") or sorted(glob.glob(r"C:\Program Files\Blender Foundation\Blender*\blender.exe"))[-1]

failed = [s for s in SCRIPTS if subprocess.run(
    [BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "-P", os.path.join(HERE, s)]).returncode]
print("FAILED:", failed if failed else "none")
sys.exit(1 if failed else 0)
