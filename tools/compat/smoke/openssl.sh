openssl genpkey -algorithm ed25519 -out k
openssl pkey -in k -pubout -out p
echo data > m
openssl pkeyutl -sign -inkey k -rawin -in m -out s
openssl pkeyutl -verify -pubin -inkey p -rawin -in m -sigfile s
