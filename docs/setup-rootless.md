# rootless Docker の導入（Ubuntu）

Ubuntu に rootless Docker を導入する手順です。詳しくは公式ドキュメント [Rootless mode](https://docs.docker.com/engine/security/rootless/) を参照してください。

> [!IMPORTANT]
> 普段使っている環境の Docker の設定が変わります。ハンズオン用の VM や、使っていない WSL のディストリビューションで試すことをおすすめします。

## 1. Docker Engine をインストールする

[公式の手順](https://docs.docker.com/engine/install/ubuntu/) に従って、apt リポジトリから `docker-ce` をインストールします。
このとき `docker-ce-rootless-extras` も一緒にインストールされます。

## 2. 必要なパッケージを入れる

```bash
sudo apt-get install -y uidmap dbus-user-session
```

## 3. rootful の Docker を止める（任意）

すでに通常の Docker デーモンが動いている場合は、混同しないように止めておきます。

```bash
sudo systemctl disable --now docker.service docker.socket
```

## 4. rootless Docker をセットアップする

sudo を付けずに、一般ユーザーで実行します。

```bash
dockerd-rootless-setuptool.sh install
systemctl --user enable --now docker
docker context use rootless
```

> [!NOTE]
> `dockerd-rootless-setuptool.sh install` を実行すると、環境変数（`PATH` や `DOCKER_HOST`）を設定するよう案内が表示されることがあります。
> その場合は案内に従って `~/.bashrc` などに追記し、`source ~/.bashrc` でシェルに読み込み直してください。

## 5. 確認する

```bash
docker info --format '{{.SecurityOptions}}'
# → "name=rootless" が含まれていれば OK

grep "$USER" /etc/subuid
# → 例: ubuntu:100000:65536

docker run --rm alpine cat /proc/self/uid_map
#          0       1000          1
#          1     100000      65536
```

`/etc/subuid` の開始番号が `100000` 以外の場合は、ハンズオン中の `100999` が別の数字（開始番号 + 999）になります。

## WSL2 で試す場合の注意

- systemd を有効にする必要があります。`/etc/wsl.conf` に次の設定を書き（編集には sudo が必要です）、**Windows 側の** PowerShell で `wsl --shutdown` を実行してから、WSL を起動し直してください。

  ```ini
  [boot]
  systemd=true
  ```

- Docker Desktop の WSL Integration が有効になっていると、`docker` コマンドが Docker Desktop につながってしまいます。Docker Desktop の Settings → Resources → WSL Integration で、使うディストリビューションの連携をオフにしてください。
