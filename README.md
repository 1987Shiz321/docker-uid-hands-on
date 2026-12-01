# rootless Docker で、ファイルの所有者が 100999 になる問題のハンズオン

## はじめに
このリポジトリはハンズオンのドラフト段階です。検証を行いながら、内容が固まり次第手書きによるハンズオンに変わります。
現在は生成AIによる文章が多く含まれておりますので、ご承知おきください。

rootless Docker で bind mount したディレクトリにコンテナがファイルを書き込むと、ホスト側から見たファイルの所有者が `100999` のような見慣れない UID になることがあります。
するとホストのユーザー（UID 1000）はそのファイルを編集も削除もできず、`git pull` や `rsync --delete` を使うデプロイ、cron で動かすバックアップなどが失敗します。

このハンズオンでは、次の流れでこの問題を体験します。

1. コンテナが作ったファイルの所有者が `100999` になることを確認する
2. そのファイルをホストから操作しようとして `Permission denied` になることを確認する
3. `sudo` を使わずに所有者を元に戻す
4. 構成を直して、ホストから普通に操作できる状態にする

## 前提環境

| 環境 | このハンズオン |
|---|---|
| Linux（Ubuntu など）+ **rootless Docker** | ✅ 再現できる |
| Linux + 通常の Docker（rootful） | ❌ 再現できない（UID の変換が起きないため） |
| Docker Desktop（Windows / Mac） | ❌ 再現できない（ファイル共有の仕組みが違うため） |

WSL2 の Ubuntu や VPS でも、rootless Docker を入れれば再現できます。導入手順は [docs/setup-rootless.md](docs/setup-rootless.md) を参照してください。

次のコマンドで、rootless Docker で動いているかを確認できます。

```bash
docker info --format '{{.SecurityOptions}}'
# → 出力に "name=rootless" が含まれていれば OK
```

## なぜ 100999 になるのか

rootless Docker は、Linux の **User Namespace** という仕組みを使って、コンテナ内の UID をホスト上の別の UID に置き換えます。
対応関係は `/etc/subuid` の設定で決まります。

```bash
$ id -u
1000
$ grep "$USER" /etc/subuid
ubuntu:100000:65536      # ← ホストの 100000 から 65536 個の UID をコンテナ用に借りている
```

この設定のとき、UID は次のように対応します。

| コンテナ内の UID | ホスト上の UID | 理由 |
|---|---|---|
| 0（root） | **1000**（自分） | rootless Docker を起動したユーザー自身に対応する |
| 1 | 100000 | subuid の先頭 |
| N（N ≥ 1） | 100000 + (N − 1) | |
| **1000** | **100999** | 100000 + 999 |

コンテナの中では UID 1000 のユーザーとして書き込んでいても、bind mount したディレクトリ（ホストのディスク）には `100999` と記録されます。
ホスト側から見ると、自分の UID（通常は 1000）とファイルの所有者である 100999 は別のユーザーなので、他人のファイルに見えてしまいます。

## 構成

```
.
├── app/              # ハンズオンで使うイメージ（alpine + シェルスクリプトのみ）
├── 01-reproduce/     # 100999 になることを再現する
├── 02-recover/       # sudo を使わずに所有者を元に戻す
├── 03-fix-uid/       # 対策 1: コンテナを root (PUID=0) で動かす
├── 04-data-dir/      # 対策 2: データを Git のチェックアウト先から出す
└── docs/
    └── setup-rootless.md
```

`app/` のイメージは、実務のアプリによくある動き方をまねています。

- `entrypoint.sh`: root で起動し、`/data` の所有者を `PUID:PGID`（初期値は 1000:1000）に揃えてから、そのユーザーに切り替えてアプリを実行する
- `app.sh`: DB・ログ・生成物に見立てたファイルを `/data` に書き込み続ける

## 進め方

各章の README に沿って、順番に進めてください。

1. [01-reproduce](01-reproduce/README.md) — 100999 を再現し、エラーを確認する
2. [02-recover](02-recover/README.md) — 所有者を元に戻す
3. [03-fix-uid](03-fix-uid/README.md) — コンテナ内の UID を見直す
4. [04-data-dir](04-data-dir/README.md) — データの置き場所を見直す

## まとめ

| やりたいこと | 方法 |
|---|---|
| ホストから操作できるファイルを作らせる | rootless Docker ではコンテナを **root（UID 0）** で動かす（`PUID=0` や `user: "0:0"`） |
| デプロイでデータを壊さない | データを Git のチェックアウト先の**外**に置いて bind mount する |
| 100999 になったファイルを戻す | `docker run --rm -v <path>:/d alpine chown -R 0:0 /d`（sudo は不要） |

> [!NOTE]
> 通常の Docker（rootful）では UID が変換されないため、`user: "1000:1000"` のようにホストと同じ UID を指定するのが定番の対策です。
> rootless Docker で同じ指定をすると、ホストでは 100999 になってしまいます。どちらの Docker を使っているかで正解が逆になる点に注意してください。
