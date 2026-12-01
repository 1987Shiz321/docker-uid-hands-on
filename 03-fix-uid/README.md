# 03. 対策 1: コンテナを root で動かす

rootless Docker では、コンテナ内の root（UID 0）がホストの自分（UID 1000）に対応します。
そこで、アプリをコンテナ内の root として動かせば、作られるファイルはホストの自分の持ち物になります。

## compose.yaml の違い

01 との違いは `environment` だけです。

```diff
 services:
   app:
     build: ../app
     init: true
+    environment:
+      PUID: "0"
+      PGID: "0"
     volumes:
       - ./data:/data
```

`PUID=0` のとき、[`entrypoint.sh`](../app/entrypoint.sh) は `/data` を `0:0` の持ち物にし、一般ユーザーに切り替えずにアプリを実行します。

## 動かしてみる

```bash
cd 03-fix-uid
docker compose up -d --build
```

数秒待ってから確認します。

```bash
ls -ln data data/*
# drwxr-xr-x 5 1000 1000 ... data  ← ホストの自分の持ち物になっている

docker compose exec app ps -o user,pid,args
# root         7 {app.sh} /bin/sh /usr/local/bin/app.sh   ← アプリはコンテナ内の root で動いている

echo "edit from host" >> data/logs/app.log   # 成功する
```

コンテナを再起動しても、所有者は 1000 のままです。

```bash
docker compose restart
ls -ln data
```

## root で動かして大丈夫？

rootless Docker のコンテナ内の root は、ホストの**一般ユーザー（1000）の権限しか持っていません**。
コンテナから抜け出されたとしても、ホストでできるのは UID 1000 のユーザーができることだけです。
そのため、rootless Docker では「コンテナ内の root で動かす」ことによる危険は、通常の Docker よりずっと小さくなります。

> [!TIP]
> `PUID` のような仕組みがないイメージでは、`compose.yaml` で `user: "0:0"` と指定すれば同じ効果があります。
> ただし、イメージの作りによっては、root で起動したあと entrypoint の中で別のユーザーに切り替えることがあります。アプリが最終的にどの UID で動いているかは、`docker compose exec <service> ps -o user,pid,args` で確認しましょう（`exec ... id` では、exec で起動したプロセスの UID しか分かりません）。

## 片付け

```bash
docker compose down
rm -rf data   # sudo なしで消せる
```

次へ: [04-data-dir](../04-data-dir/README.md)
