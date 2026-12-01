# 01. 100999 を再現する

## コンテナを起動する

```bash
cd 01-reproduce
docker-compose up -d --build
```

数秒待ってから、ホスト側でファイルの所有者を確認します（`-n` を付けると、ユーザー名ではなく UID の数字で表示されます）。

```bash
ls -ln
ls -ln data data/*
```

出力例:

```
drwxr-xr-x 5 100999 100999 4096 ... data

data:
drwxr-xr-x 2 100999 100999 4096 ... db
drwxr-xr-x 2 100999 100999 4096 ... generated
drwxr-xr-x 2 100999 100999 4096 ... logs

data/db:
-rw-r--r-- 1 100999 100999 15 ... app.db
...
```

`data` ディレクトリもその中のファイルも、所有者が `100999` になっています。

## コンテナの中から見てみる

同じファイルをコンテナの中から見ると、所有者は `1000` です。

```bash
docker-compose exec app ps -o user,pid,args
# USER     PID   COMMAND
# root         1 /sbin/docker-init -- entrypoint.sh app.sh
# appuser      7 {app.sh} /bin/sh /usr/local/bin/app.sh   ← アプリは appuser (UID 1000) で動いている
# root        15 ps -o user,pid,args

docker-compose exec app ls -ln /data
# drwxr-xr-x 2 1000 1000 ... db  ← コンテナの中では 1000
```

> [!NOTE]
> `docker-compose exec app id` を実行すると、`uid=0(root)` と表示されます。
> `exec` はイメージの既定のユーザー（ここでは root）で新しいプロセスを起動するため、entrypoint が切り替えたアプリの UID は分かりません。
> アプリの UID を確認するには、上のように `ps` を使ってください。

コンテナ内の UID とホストの UID の対応表は、`/proc/self/uid_map` で確認できます。

```bash
docker-compose exec app cat /proc/self/uid_map
#          0       1000          1   ← コンテナ内 0 から 1 個 → ホスト 1000 から
#          1     100000      65536   ← コンテナ内 1 から 65536 個 → ホスト 100000 から
```

コンテナ内の 1000 は 2 行目の範囲に入るので、ホストでは 100000 + (1000 − 1) = **100999** になります。

## ホストから操作してみる

ホストのユーザー（UID 1000）で、コンテナが作ったファイルを操作してみます。

```bash
# 編集する
echo "edit from host" >> data/logs/app.log
# → Permission denied

# ファイルを追加する
touch data/new.txt
# → touch: cannot touch 'data/new.txt': Permission denied

# 削除する（デプロイで古いファイルを消す処理などに相当）
rm -rf data
# → rm: cannot remove 'data/...': Permission denied

# 所有者を自分に戻そうとする
chown -R "$(id -u):$(id -g)" data
# → chown: changing ownership of 'data/...': Operation not permitted
```

どの操作もエラーになります。実際の運用では、次のような場面で問題になります。

- `git pull` や `rsync --delete` を使うデプロイが、データディレクトリを更新・削除できずに失敗する
- cron などで動かすバックアップが、パーミッションの設定によってはファイルを読めずに失敗する

## なぜこうなるのか

[`app/entrypoint.sh`](../app/entrypoint.sh) は次の処理をしています。

```sh
chown -R "$PUID:$PGID" /data          # PUID/PGID の初期値は 1000
exec su-exec "$PUID:$PGID" "$@"       # UID 1000 に切り替えてアプリを実行
```

「root で起動して、一般ユーザーに切り替えてから実行する」のは、通常の Docker ではセキュリティ上よい書き方です。
しかし rootless Docker では、コンテナ内の UID 1000 がホストの 100999 に変換されるため、ホストの自分とは別のユーザーの持ち物になってしまいます。

## 片付け

コンテナを止めます。ホストに作られた `data` ディレクトリは消さずに残しておいてください（次の章で使います）。
次の章も、この `01-reproduce` ディレクトリで作業します。

```bash
docker-compose down
```

次へ: [02-recover](../02-recover/README.md)
