# Практическая работа № 13

Packer собирает образ Ubuntu 24.04 для QEMU. Во время сборки роль Ansible устанавливает Python, Flask, Gunicorn и Nginx и копирует конфигурацию приложения. Отдельный playbook создаёт ВМ из готового образа, запускает службы и проверяет страницу по HTTP.

## Сборка образа

На хосте Linux x86-64 нужны Packer, Ansible Core, QEMU (`qemu-system-x86_64`, `qemu-img`), `xorriso`, OpenSSH и `curl`. В шаблоне используется программное ускорение TCG. Нужен доступ к Ubuntu Cloud Images и репозиториям пакетов Ubuntu.

Команды выполняются из корня репозитория. Две пары ключей создаются локально при первом запуске.

```bash
mkdir -p .state
ssh-keygen -t ed25519 -N '' -f .state/build_ed25519
ssh-keygen -t ed25519 -N '' -f .state/deploy_ed25519
packer init .
packer validate .
packer build .
```

Готовый образ находится в `.state/image/flask-ubuntu-24.04.qcow2`. Packer требует, чтобы каталога `.state/image` ещё не было. Для повторной сборки используйте чистую рабочую копию, если прежний образ нужен развёрнутой ВМ. При завершении сборки Packer удаляет из гостевой системы авторизованный ключ сборки и ключи SSH-сервера. Для новой ВМ cloud-init добавляет открытый ключ развёртывания и генерирует её собственные ключи SSH-сервера.

## Развёртывание

```bash
ansible-playbook -i ansible/inventory.yml ansible/deploy.yml
curl -fsSI http://127.0.0.1:18013/healthz
curl -fsS http://127.0.0.1:18013/healthz
curl -fsS http://127.0.0.1:18013/
```

`vm_image` в `ansible/group_vars/all.yml` указывает на образ Packer. Другой путь можно передать как `-e vm_image=/path/to/image.qcow2`. QEMU использует его как родительский диск, а изменения пишет в `.state/vm-hse-flask-13/root.qcow2`. Адрес `127.0.0.1:18013` на хосте ведёт на порт 80 гостевой ВМ. Nginx передаёт запросы Gunicorn на `127.0.0.1:8000` внутри гостевой системы.

Для проверки автозапуска запустите playbook с перезагрузкой. Сразу после восстановления SSH он проверит ответы Flask через Nginx.

```bash
ansible-playbook -i ansible/inventory.yml ansible/deploy.yml -e vm_check_reboot=true
ansible-playbook -i ansible/inventory.yml ansible/deploy.yml
qemu-img info -U --backing-chain .state/vm-hse-flask-13/root.qcow2
```

При повторе с теми же параметрами playbook использует существующие диск и процесс QEMU. Вывод сборки, развёртывания и проверок находится в [evidence](evidence/).
