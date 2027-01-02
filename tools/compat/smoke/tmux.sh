tmux new-session -d -s k
tmux send-keys -t k 'echo $((6*7)) > out' Enter
sleep 3
grep -x 42 out
tmux kill-server
