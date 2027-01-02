# needs: tmux
tmux new-session -d -s k -x 120 -y 40 htop
sleep 4
tmux capture-pane -p -t k > screen
grep -q PID screen || { cat screen; false; }
tmux kill-server
