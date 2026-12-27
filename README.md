# APM apt repository

Installs [APM](https://apmwebsite.vercel.app), the Advanced Password Manager, on Debian, Ubuntu and distributions based on them.

Add the repository once:

```sh
sudo apt install -y curl
sudo install -d /etc/apt/keyrings
sudo curl -fsSL https://github.com/apms-org/apt/releases/download/stable/apm.asc -o /etc/apt/keyrings/apm.asc
echo "deb [signed-by=/etc/apt/keyrings/apm.asc] https://github.com/apms-org/apt/releases/download/stable ./" | sudo tee /etc/apt/sources.list.d/apm.list
sudo apt update
```

Then install what you want:

| Package | What it is | Processors |
|---|---|---|
| `sudo apt install pm` | The `pm` command, from [apms-org/cli](https://github.com/apms-org/cli) | amd64, arm64 |
| `sudo apt install apm-desktop` | The desktop app, from [apms-org/gui](https://github.com/apms-org/gui) | amd64 |

`sudo apt update && sudo apt upgrade` keeps them up to date.

To remove the repository, delete `/etc/apt/sources.list.d/apm.list` and `/etc/apt/keyrings/apm.asc`.

## How it works

The [Publish](.github/workflows/publish.yml) workflow downloads the latest `pm` and desktop app releases, wraps `pm` in a `.deb`, and writes a signed index with `build.sh`. It then installs both packages in clean Debian and Ubuntu containers with `test.sh`, and uploads everything to the [stable](https://github.com/apms-org/apt/releases/tag/stable) release, which is the repository apt reads.

It runs after each release of either package. To run it by hand:

```sh
gh workflow run publish.yml -R apms-org/apt
```

The `APT_GPG_KEY` secret is the signing key, exported with `gpg --export-secret-keys` and base64-encoded. If it is lost, everyone who added the repository has to download the new `apm.asc`.
