"""Sets the server the app connects to: python3 phnogram/configure.py <host> <port>"""
import ipaddress
import pathlib
import re
import sys

SOURCE = pathlib.Path(__file__).resolve().parent.parent / "submodules/MtProtoKit/Sources/MTDatacenterAddress.m"


def configured(text: str, host: str, port: str) -> str:
    # The connection code dials an address and does not look up names.
    address = ipaddress.ip_address(host)
    if not (port.isdigit() and 0 < int(port) < 65536):
        raise ValueError(f"not a port: {port!r}")
    text, hosts = re.subn(r'(#define PHNO_SERVER_HOST ).*', rf'\g<1>@"{address}"', text)
    text, ports = re.subn(r"(#define PHNO_SERVER_PORT ).*", rf"\g<1>{int(port)}", text)
    if (hosts, ports) != (1, 1):
        raise ValueError("the server settings were not found in MTDatacenterAddress.m")
    return text


def self_test() -> None:
    sample = '#define PHNO_SERVER_HOST @"127.0.0.1"\n#define PHNO_SERVER_PORT 2443\n'
    assert configured(sample, "203.0.113.7", "443") == '#define PHNO_SERVER_HOST @"203.0.113.7"\n#define PHNO_SERVER_PORT 443\n'
    for host, port in (('1.2.3.4"', "1"), ("example.com", "443"), ("1.2.3.4", "0"), ("1.2.3.4", "x")):
        try:
            configured(sample, host, port)
        except ValueError:
            continue
        raise AssertionError((host, port))


if __name__ == "__main__":
    self_test()
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    try:
        result = configured(SOURCE.read_text(encoding="utf-8"), sys.argv[1], sys.argv[2])
    except ValueError as error:
        sys.exit(f"error: {error}")
    SOURCE.write_text(result, encoding="utf-8", newline="\n")
    print(f"the app will connect to {sys.argv[1]} port {sys.argv[2]}")
