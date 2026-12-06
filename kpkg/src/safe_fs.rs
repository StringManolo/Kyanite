use std::fs::File;
use std::io::Read;
use std::path::{Component, Path};
use std::ffi::OsString;

// Prevent CWE-59
use rustix::fs::{
    fstat, openat, unlinkat, AtFlags, FileType, Mode, OFlags,
};
use sha2::{Digest, Sha256};

fn open_parent(root: &Path, path: &Path) -> Option<(File, OsString)> {
    let mut components = Vec::new();

    for component in path.components() {
        match component {
            Component::Normal(name) => components.push(name.to_os_string()),
            Component::CurDir => {}
            _ => return None,
        }
    }

    let name = components.pop()?;

    let mut current = File::open(root).ok()?;

    for component in components {
        let fd = openat(
            &current,
            &component,
            OFlags::RDONLY
                | OFlags::DIRECTORY
                | OFlags::NOFOLLOW
                | OFlags::CLOEXEC,
            Mode::empty(),
        )
        .ok()?;

        current = File::from(fd);
    }

    Some((current, name))
}

pub fn sha256_file(root: &Path, path: &Path) -> Option<String> {
    let (parent, name) = open_parent(root, path)?;

    let fd = openat(
        &parent,
        &name,
        OFlags::RDONLY
            | OFlags::NOFOLLOW
            | OFlags::CLOEXEC
            | OFlags::NONBLOCK,
        Mode::empty(),
    )
    .ok()?;

    let stat = fstat(&fd).ok()?;

    if FileType::from_raw_mode(stat.st_mode) != FileType::RegularFile {
        return None;
    }

    let mut file = File::from(fd);
    let mut hasher = Sha256::new();
    let mut buffer = [0u8; 65536];

    loop {
        let n = file.read(&mut buffer).ok()?;
        if n == 0 {
            break;
        }
        hasher.update(&buffer[..n]);
    }

    Some(hex::encode(hasher.finalize()))
}

pub fn remove_file(root: &Path, path: &Path) -> bool {
    let Some((parent, name)) = open_parent(root, path) else {
        return false;
    };

    unlinkat(&parent, &name, AtFlags::empty()).is_ok()
}

pub fn remove_dir(root: &Path, path: &Path) -> bool {
    let Some((parent, name)) = open_parent(root, path) else {
        return false;
    };

    unlinkat(&parent, &name, AtFlags::REMOVEDIR).is_ok()
}


#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::time::{SystemTime, UNIX_EPOCH};

    fn test_dir(name: &str) -> std::path::PathBuf {
        let id = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();

        let path = std::env::temp_dir()
            .join(format!("kpkg-safe-fs-{}-{}-{}", name, std::process::id(), id));

        fs::create_dir_all(&path).unwrap();
        path
    }

    #[test]
    fn hashes_regular_file() {
        let root = test_dir("hash");
        fs::write(root.join("test.txt"), b"hello").unwrap();

        let hash = sha256_file(&root, Path::new("test.txt"));

        assert_eq!(
            hash,
            Some("2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824".to_string())
        );

        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn refuses_symlink_parent() {
        let root = test_dir("parent");
        let outside = test_dir("outside");

        fs::write(outside.join("victim"), b"important").unwrap();

        std::os::unix::fs::symlink(&outside, root.join("link")).unwrap();

        assert_eq!(
            sha256_file(&root, Path::new("link/victim")),
            None
        );

        assert!(!remove_file(&root, Path::new("link/victim")));
        assert!(outside.join("victim").exists());

        fs::remove_dir_all(root).unwrap();
        fs::remove_dir_all(outside).unwrap();
    }

    #[test]
    fn final_symlink_is_not_followed() {
        let root = test_dir("final");
        let outside = test_dir("target");

        fs::write(outside.join("victim"), b"important").unwrap();

        std::os::unix::fs::symlink(
            outside.join("victim"),
            root.join("link"),
        ).unwrap();

        assert_eq!(
            sha256_file(&root, Path::new("link")),
            None
        );

        assert!(remove_file(&root, Path::new("link")));

        assert!(!root.join("link").exists());
        assert!(outside.join("victim").exists());

        fs::remove_dir_all(root).unwrap();
        fs::remove_dir_all(outside).unwrap();
    }

    #[test]
    fn refuses_symlink_directory_removal() {
        let root = test_dir("dir");
        let outside = test_dir("target-dir");

        fs::write(outside.join("victim"), b"important").unwrap();

        std::os::unix::fs::symlink(
            &outside,
            root.join("link"),
        ).unwrap();

        assert!(!remove_dir(&root, Path::new("link")));
        assert!(outside.join("victim").exists());

        fs::remove_dir_all(root).unwrap();
        fs::remove_dir_all(outside).unwrap();
    }
}

