from setuptools import setup

setup(
    name="targetedkerberoast-runner",
    version="0.0.0",
    description="Isolated pipx wrapper exposing the unmodified upstream targetedKerberoast.py script",
    scripts=["targetedKerberoast.py"],
    install_requires=[
        "ldap3",
        "pyasn1",
        "impacket",
        "rich",
        "pycryptodome",
    ],
)
