# needs: gcc
printf 'fn main(){let h=std::thread::spawn(||(1..=8).sum::<u32>()+6);println!("{}",h.join().unwrap());}\n' > main.rs
rustc main.rs -o a
./a | grep -x 42
