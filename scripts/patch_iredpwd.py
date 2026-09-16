#!/usr/bin/env python3
import re

with open('/opt/www/iRedAdmin-2.8.1/libs/iredpwd.py', 'r') as f:
    content = f.read()

old = '''def verify_password_with_doveadmpw(challenge_password: Union[str, bytes],
                                   plain_password: str) -> bool:
    """Verify password hash with `doveadm pw` command."""
    if isinstance(challenge_password, bytes):
        challenge_password = challenge_password.decode()

    try:
        cmd = [
            "doveadm",
            "pw",
            "-t",
            challenge_password.strip(),
            "-p",
            plain_password.strip(),
        ]

        _return_code = subprocess.call(cmd, stdin=None, stdout=None, stderr=None, shell=False)
        if _return_code == 0:
            return True
    except:
        pass

    return False'''

new = '''def verify_password_with_doveadmpw(challenge_password: Union[str, bytes],
                                   plain_password: str) -> bool:
    """Verify CRYPT password hash using Python crypt module."""
    if isinstance(challenge_password, bytes):
        challenge_password = challenge_password.decode()
    challenge_password = challenge_password.strip()
    plain_password = plain_password.strip()
    if challenge_password.upper().startswith("{CRYPT}"):
        challenge_password = challenge_password[7:]
    try:
        import crypt
        hashed = crypt.crypt(plain_password, challenge_password)
        return hashed == challenge_password
    except:
        pass
    return False'''

content = content.replace(old, new)

with open('/opt/www/iRedAdmin-2.8.1/libs/iredpwd.py', 'w') as f:
    f.write(content)

print('iredpwd.py patched')