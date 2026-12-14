from setuptools import setup

setup(
    name="pkinittools-runner",
    version="0.0.0",
    description="Isolated pipx wrapper exposing the unmodified upstream PKINITtools scripts",
    scripts=["getnthash.py", "gets4uticket.py", "gettgtpkinit.py"],
    install_requires=[
        "impacket",
        "minikerberos",
        "oscrypto",
        "asn1crypto",
    ],
)
