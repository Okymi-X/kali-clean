from setuptools import setup

setup(
    name="gmsadumper-runner",
    version="0.0.0",
    description="Isolated pipx wrapper exposing the unmodified upstream gMSADumper.py script",
    scripts=["gMSADumper.py"],
    install_requires=[
        "impacket",
        "ldap3",
        "pycryptodomex",
        "pycryptodome",
    ],
)
