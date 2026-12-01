# 04. 対策 2: データを Git のチェックアウト先から出す

03 で所有者の問題は解決しました。しかし、データ（DB・ログ・生成物）がアプリのソースコードと同じディレクトリにあると、次のような危険が残ります。

- `rsync --delete` や `git clean -fdx` を使うデプロイで、**DB が消える**
- `.gitignore` に書き忘れると、データが Git の管理対象になる
- 将来イメージを変えて UID が変わると、01 と同じ問題がまた起きる

そこで、データはチェックアウト先の**外**に置き、そこを bind mount します。
デプロイが触るのはソースコードだけになり、データとぶつからなくなります。

```
~/docker-uid-hands-on/          ← Git のチェックアウト先（デプロイが更新する）
~/docker-uid-hands-on-data/     ← データ（デプロイは触らない）
    ├── db/
    ├── logs/
    └── generated/
```

実際の運用では、`/srv/<アプリ名>/` などに置くのが一般的です。

## compose.yaml の違い

03 との違いは、`volumes` のマウント元だけです。

```diff
     volumes:
-      - ./data:/data
+      - ${HOME}/docker-uid-hands-on-data:/data
```

## 動かしてみる

```bash
cd 04-data-dir
docker compose up -d --build
```

数秒待ってから確認します。

```bash
ls -ln ~/docker-uid-hands-on-data ~/docker-uid-hands-on-data/*
# 所有者は 1000（03 の対策も入れているため）

git status
# データはリポジトリの外にあるので、何も表示されない
```

デプロイの代わりに、リポジトリの中を掃除してみます。データには影響しません。

```bash
git clean -fdx -n   # -n は「消す予定のファイルを表示するだけ」。データは含まれない
ls ~/docker-uid-hands-on-data/db
# app.db  ← 残っている
```

## バックアップの対象パスも変える

データの場所を変えたら、バックアップスクリプトの対象パスも合わせて変更します。

```bash
tar czf "backup-$(date +%F).tar.gz" -C "$HOME/docker-uid-hands-on-data" db logs generated
```

03 の対策で所有者が自分になっているので、ホストのユーザーのまま問題なく読み取れます。

## 片付け

```bash
docker compose down
rm -rf ~/docker-uid-hands-on-data
```

お疲れさまでした。全体のまとめは [トップの README](../README.md#まとめ) を参照してください。
