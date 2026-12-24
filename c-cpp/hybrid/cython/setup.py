"""Build the Cython extension. CMake runs it (target build_cython).

CYTHON_OUT is the folder for the module; generated C++ and objects go below it.
"""

import os
from pathlib import Path

import numpy
from Cython.Build import cythonize
from setuptools import Extension, setup

ROOT = Path(__file__).resolve().parent.parent
OUT = Path(os.environ.get("CYTHON_OUT", ROOT / "cmake-build-linux-debug" / "python"))

extensions = [
    Extension(
        "wrapper",
        # the project's code goes into the module too (main.cpp is the program's)
        [
            "wrapper.pyx",
            *sorted(str(f) for f in (ROOT / "src").rglob("*.cpp") if f.name != "main.cpp"),
        ],
        include_dirs=[str(ROOT / "include"), str(ROOT / "src"), numpy.get_include()],
        language="c++",
        extra_compile_args=["-std=c++20"],
    )
]

setup(
    name="wrapper",
    ext_modules=cythonize(extensions, language_level=3, build_dir=str(OUT / "cython")),
    script_args=["build_ext"],
    options={"build_ext": {"build_lib": str(OUT), "build_temp": str(OUT / "obj")}},
)
