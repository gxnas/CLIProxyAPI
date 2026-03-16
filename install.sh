#!/bin/bash

set -e

INSTALL_DIR="/root/cliproxyapi"
SERVICE_NAME="cliproxyapi"
BINARY_NAME="cliproxyapi"

detect_arch() {
    ARCH=$(uname -m)

    case $ARCH in
        x86_64)
            FILE_ARCH="amd64"
            ;;
        aarch64)
            FILE_ARCH="arm64"
            ;;
        *)
            echo "Unsupported architecture: $ARCH"
            exit 1
            ;;
    esac
}

get_latest_version() {
    echo "[INFO] Fetching latest version..."

    VERSION=$(curl -Ls -o /dev/null -w %{url_effective} \
    https://github.com/router-for-me/CLIProxyAPI/releases/latest \
    | awk -F/ '{print $NF}')

    VERSION_NUM=${VERSION#v}

    echo "[INFO] Latest version: $VERSION"
}

download_release() {

    URL="https://github.com/router-for-me/CLIProxyAPI/releases/download/${VERSION}/CLIProxyAPI_${VERSION_NUM}_linux_${FILE_ARCH}.tar.gz"

    echo "[INFO] Downloading $URL"

    wget -O cliproxyapi.tar.gz "$URL"
}

install_binary() {

    echo "[INFO] Extracting..."
    tar -xzf cliproxyapi.tar.gz

    if [ -f cli-proxy-api ]; then
        mv cli-proxy-api $BINARY_NAME
    fi

    chmod +x $BINARY_NAME
}

create_config() {

    if [ ! -f config.yaml ]; then

        echo "[INFO] Creating config.yaml"

cat > config.yaml <<EOF
server:
  port: 8317

log:
  level: info
EOF

    fi
}

create_service() {

cat > /etc/systemd/system/${SERVICE_NAME}.service <<EOF
[Unit]
Description=CLIProxyAPI
After=network.target

[Service]
Type=simple
WorkingDirectory=$INSTALL_DIR
ExecStart=$INSTALL_DIR/$BINARY_NAME
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable ${SERVICE_NAME}
}

start_service() {

    systemctl restart ${SERVICE_NAME}

    echo ""
    echo "Service status:"
    systemctl status ${SERVICE_NAME} --no-pager
}

install() {

    echo "[INFO] Installing CLIProxyAPI..."

    mkdir -p $INSTALL_DIR
    cd $INSTALL_DIR

    detect_arch
    get_latest_version
    download_release
    install_binary
    create_config
    create_service
    start_service
	mkdir -p $INSTALL_DIR/auth

    echo ""
    echo "Installation completed"
}

upgrade() {

    echo "[INFO] Upgrading CLIProxyAPI..."

    cd $INSTALL_DIR

    detect_arch
    get_latest_version
    download_release
    install_binary

    systemctl restart ${SERVICE_NAME}

    echo "Upgrade completed"
}

uninstall() {

    echo "[INFO] Uninstalling CLIProxyAPI..."

    systemctl stop ${SERVICE_NAME} || true
    systemctl disable ${SERVICE_NAME} || true

    rm -f /etc/systemd/system/${SERVICE_NAME}.service
    systemctl daemon-reload

    rm -rf $INSTALL_DIR

    echo "Uninstall completed"
}

case "$1" in
install)
install
;;

upgrade)
upgrade
;;

uninstall)
uninstall
;;

*)
echo "Usage:"
echo ""
echo "bash install.sh install     # 安装"
echo "bash install.sh upgrade     # 升级"
echo "bash install.sh uninstall   # 卸载"
;;
esac
