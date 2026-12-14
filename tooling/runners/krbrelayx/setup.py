from setuptools import setup, find_packages

setup(
    name="krbrelayx-runner",
    version="0.0.0",
    description="Isolated pipx wrapper exposing the unmodified upstream krbrelayx scripts and lib package",
    packages=find_packages(include=["lib", "lib.*"]),
    scripts=["addspn.py", "dnstool.py", "krbrelayx.py", "printerbug.py"],
    install_requires=[
        "impacket",
        "ldap3",
        "ldap3-ad-auth",
        "dnspython",
    ],
)
