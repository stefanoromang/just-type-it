import Darwin

guard CommandLine.arguments.count == 3 else { exit(2) }
if renameatx_np(AT_FDCWD, CommandLine.arguments[1], AT_FDCWD, CommandLine.arguments[2], UInt32(RENAME_SWAP)) != 0 {
    perror("atomic bundle swap")
    exit(1)
}
