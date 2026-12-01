// 部屋のページの設定（公開版）。このファイルを config.js という名前で写して書き換える。config.js は git に入れない（パスワードが入るため）。
// OBS の WebSocket の接続先とパスワード（OBS の「ツール」→「WebSocket サーバー設定」）
window.OBS_WS = { url: "ws://127.0.0.1:4455", password: "" };
window.ROOM = {
  scene: "ルーム_歌っちゃ王練習部屋",   // この部屋を出す場面の名前
  avatarSource: "部長 歌っちゃ王",       // 曲を流している間に左へ寄せるアバターのソース名（なければ動かさない）
  placesUrl: "places.json",             // アバターの元の位置 {"<ソース名>": {"x":…, "y":…, "left_dx":…}}（なければ OBS の今の位置を使う）
  avatarModel: "",                      // アバターのページ（../avatar/）が読む Live2D のモデル（model3.json の場所。例: "../models/MyAvatar/MyAvatar.model3.json"）
  models: {},                           // 右に立たせる Live2D のキャラクター。例: { taro: "../models/Taro/Taro.model3.json" }（空なら出さない）
};
