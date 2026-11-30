# Samba Retro

[Русская версия](README.md)

A Docker-based Samba 3.0.37 server designed to provide a shared file workspace between modern Linux systems and computers running legacy operating systems such as OS/2 and MS-DOS.

One possible application is software development for retro computers using modern editors, version control systems and other development tools on Linux, while compiling and testing programs in their original environment.

## Build environment

Samba is compiled from unmodified original sources using a historical Debian Lenny environment.

- Samba 3.0.37 (2009)
- Debian 5.0 Lenny
- GCC 4.3.2
- GNU Make 3.81
- glibc 2.7

The Dockerfile uses a multi-stage build to separate the compilation environment from the runtime environment.

## Source code

Download the original Samba source archive:

```sh
wget https://download.samba.org/pub/samba/samba-3.0.37.tar.gz
```

Verify the checksum:

```sh
sha256sum samba-3.0.37.tar.gz
```

Expected SHA256 checksum:

```
bb67c0e13d4ccbd84b9200c8739393fdd9b3145b5aad216934dc670f0fcea266
```

The source archive is excluded from the Git repository.

## First-time setup

From the project root, create the local configuration files from the templates:

```sh
cp .env.example .env
cp smb.conf.example smb.conf
```

If these files already exist, use the existing copies. Git ignores both files.

### User configuration

An unprivileged user account is used to access shared files.

The following parameters are provided as an example:

| Parameter | Value |
|---|---|
| Username | myuser |
| UID | 1001 |
| GID | 100 |

The username and numerical identifiers must be adapted to the host configuration.

Matching numerical user and group identifiers are used to ensure consistent file ownership inside the container and on the host.

Set `SAMBA_USER`, `SAMBA_UID`, and `SAMBA_GID` in `.env`. Docker Compose passes these required values to the Dockerfile, which creates the user when building the image. Use the same username in `valid users` in `smb.conf` and in the `smbpasswd -a` command.

The current base image includes a group with GID `100`. If you change the base image or set a different `SAMBA_GID`, verify that the base image contains a group with the selected GID.

Before starting the server, adjust `smb.conf` as described in [Network configuration](#network-configuration).

### Container time zone

The `TZ` setting controls the Samba server’s local time. This matters for legacy SMB clients because the `SMB_DATE` and `SMB_TIME` fields represent server-local time.

If the Linux host and retro clients use the same time zone, set that time zone in your local `.env` so the clients display file times in their local time.

Compose defaults to UTC when `TZ` is unset or empty. To use another time zone, set its IANA name in your local `.env`, for example `TZ=Europe/Berlin`. To select UTC explicitly, set `TZ=UTC`.

For a running service, apply the change with `docker compose up -d --no-build` from the project root. No image rebuild is required.

## Build the image

```sh
docker compose build
```

## Host directories

| Directory | Purpose |
|---|---|
| /srv/smb/retro | Shared files |
| /srv/smb/private | Persistent Samba authentication data |

Prepare both directories before starting a container for the first time, including before running `docker compose run`. Compose requires both paths to exist.

For a new installation, create the directories as shown below. Replace `1001` and `100` with `SAMBA_UID` and `SAMBA_GID` from `.env`.

```sh
sudo install -d -o 1001 -g 100 -m 0755 /srv/smb/retro
sudo install -d -o root -g root -m 0700 /srv/smb/private
```

If the directories already exist, check their ownership and permissions. The selected user and group must own the shared directory. The `private` directory must be owned by `root:root` and have mode `0700`.

On hosts with SELinux, the Compose `Z` option sets a private SELinux label on the mounted paths.

## Create a Samba user

During initial setup, create the Samba account with the following command:

```sh
docker compose run --rm samba smbpasswd -a myuser
```

If the server is already running, run the command in the existing container:

```sh
docker compose exec samba smbpasswd -a myuser
```

In either command, replace `myuser` with the value of `SAMBA_USER` in `.env`. The Samba password is set independently of the Linux user password.

## Start the server

```sh
docker compose up -d
```

The container starts automatically when Docker starts, unless explicitly stopped or removed.

## Stop the server

It is recommended to disconnect network drives on legacy clients before stopping or recreating the container.

```sh
docker compose down
```

## Network configuration

Example local network configuration:

| Parameter | Value |
|---|---|
| Server name | MYLINUX |
| Workgroup | WORKGROUP |
| Share | RETRO |
| Server IP address | 192.168.1.10 |
| OS/2 client IP address | 192.168.1.20 |
| DOS client IP address | 192.168.1.21 |

Network parameters must be adapted to the local network configuration.

The container uses host networking for NetBIOS compatibility.

Firewall access must be restricted to authorized clients.

## Connect a network drive in OS/2

```cmd
net use g: \\mylinux\retro
```

Disconnect:

```cmd
net use g: /delete
```

## Tested configuration

- Host: openSUSE Leap 16.0
- Client: OS/2 Warp Connect 3.0
- OS/2 FixPak 40, Revision 8.264
- MPTS WR08610 + WR08621
- TCP/IP UN00959
- IBM Peer for OS/2
- SELinux in enforcing mode

Bidirectional file access has been successfully tested. Files created by the client have the correct numerical owner and group identifiers on the host.

### Transfer performance

Test file size: 45,374,424 bytes.

Network link speed: 100 Mbps.

| Direction | Time | Throughput |
|---|---:|---:|
| Linux → OS/2 | 6.11 s | 7.08 MiB/s |
| OS/2 → Linux | 5.56 s | 7.78 MiB/s |

Delays have been observed when connecting and disconnecting network drives. The cause has not yet been determined.

MS-DOS compatibility has yet to be tested.

## Security considerations

Samba 3.0.37 is obsolete software and uses legacy network protocols and authentication mechanisms.

Containerization does not eliminate vulnerabilities in obsolete software.

This server is intended exclusively for trusted retro computers on a local network. It must not be exposed to the Internet.

Authentication data and shared files are stored outside the container and are not included in the Git repository.
