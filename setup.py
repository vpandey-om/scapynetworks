from setuptools import setup, find_packages

setup(
    name="survom-scapycell",
    version="1.0.0",
    # Notice we added run_grn_analysis right here:
    py_modules=["cli", "scanpy_pipeline", "app", "sc_callbacks", "globals", "run_grn_analysis"],
    install_requires=[
        "scanpy",
        "dash",
        "pandas"
    ],
    entry_points={
        "console_scripts": [
            "survom-analyze=cli:main"
        ]
    }
)