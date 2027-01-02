# needs: openssh-client
ssh-keygen -q -t ed25519 -N '' -f host
ssh-keygen -q -t ed25519 -N '' -f user
cp user.pub auth
mkdir -p /run/sshd
$(command -v sshd) -f /dev/null -h $PWD/host -p 40122 -o ListenAddress=127.0.0.1 -o AuthorizedKeysFile=$PWD/auth -o StrictModes=no -o PermitRootLogin=yes -o PidFile=$PWD/pid -E $PWD/sshd.log || { cat sshd.log; false; }
sleep 2
ssh -i user -p 40122 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes root@127.0.0.1 'echo ssh42' | grep -x ssh42 || { cat sshd.log; false; }
