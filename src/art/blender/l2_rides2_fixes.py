"""Pass 16 leftovers on existing ride assets (R2b RibbonArm ribbons, R4 ZipTrolley fit to the 0.7 rope): re-runs the
pass-14/15 scripts for ONE asset each with renders pointed at shots/blender/pass16 (pass 15 stays the baseline).
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_rides2_fixes.py"""
import os, sys, runpy
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import l2_rides2_util  # noqa: F401  (sets l2_rides_util.PASS to pass16)

for script, only in (("l2_rides_ribbon.py", "RibbonArm"), ("l2_rides_zip.py", "ZipTrolley")):
    os.environ["L2_ONLY"] = only
    import l2_rides_util as R
    R.ONLY = only                                   # read at import; the module is already loaded
    runpy.run_path(os.path.join(HERE, script), run_name="__main__")
