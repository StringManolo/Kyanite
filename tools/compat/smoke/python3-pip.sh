# needs: python3-venv
python3 -m venv v
v/bin/pip install --no-cache-dir six==1.17.0
v/bin/python -c 'import six, ssl, sqlite3, ctypes, lzma; print(six.__version__)' | grep -x 1.17.0
