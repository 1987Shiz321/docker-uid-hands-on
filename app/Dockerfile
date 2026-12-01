FROM alpine:3

# su-exec: root から一般ユーザーに切り替えてコマンドを実行するための小さなツール
RUN apk add --no-cache su-exec \
 && adduser -D -u 1000 appuser

COPY entrypoint.sh app.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/app.sh

ENTRYPOINT ["entrypoint.sh"]
CMD ["app.sh"]
