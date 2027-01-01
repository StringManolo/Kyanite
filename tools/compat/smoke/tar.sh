mkdir -p /tmp/d/o && echo x > /tmp/d/f && tar -C /tmp/d -czf /tmp/t.tgz f && tar -C /tmp/d/o -xzf /tmp/t.tgz && grep -q x /tmp/d/o/f
