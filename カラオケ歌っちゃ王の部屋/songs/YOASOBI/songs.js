// make_songs.py が書く。歌っちゃ王の曲（ガイドあり・ガイドなしの動画 ID）
const SONGS_ARTIST = "YOASOBI";
const SONGS = [
 {
  "title": "Biri-Biri",
  "artist": "YOASOBI",
  "guide": "ZtajgLpcIlE",
  "noguide": "-fJ94D97asI",
  "yomi": "Biri-Biri",
  "seconds": 191
 },
 {
  "title": "HEART BEAT",
  "artist": "YOASOBI",
  "guide": "GMQpVuaeSqI",
  "noguide": "8sisf1Dv7X4",
  "yomi": "HEART BEAT",
  "seconds": 345
 },
 {
  "title": "PLAYERS",
  "artist": "YOASOBI",
  "guide": "P8mT3LgOtFs",
  "noguide": "Zw2qLtkfGyc",
  "yomi": "PLAYERS",
  "seconds": 215
 },
 {
  "title": "UNDEAD",
  "artist": "YOASOBI",
  "guide": "ntKEoZlICIg",
  "noguide": "cxt5SFP6gVc",
  "yomi": "UNDEAD",
  "seconds": 196
 },
 {
  "title": "Watch me!",
  "artist": "YOASOBI",
  "guide": "dZxih9fRbL0",
  "noguide": "DBIB7ATP-7w",
  "yomi": "Watch me!",
  "seconds": 196
 },
 {
  "title": "アイドル",
  "artist": "YOASOBI",
  "guide": "OACeSvKy6po",
  "noguide": "xzEW-A8mEsE",
  "yomi": "あいどる",
  "seconds": 221
 },
 {
  "title": "アドベンチャー",
  "artist": "YOASOBI",
  "guide": "gzrEsdQlu2s",
  "noguide": "bU9i2odN1kI",
  "yomi": "あどべんちゃー",
  "seconds": 209
 },
 {
  "title": "アドレナ",
  "artist": "YOASOBI",
  "guide": "tVm8f5NkGQ0",
  "noguide": "SjqgQoUcEjw",
  "yomi": "あどれな",
  "seconds": 189
 },
 {
  "title": "あの夢をなぞって",
  "artist": "YOASOBI",
  "guide": "bxLxuTNNBWM",
  "noguide": "ikhuvWHm4P8",
  "yomi": "あのゆめをなぞって",
  "seconds": 248
 },
 {
  "title": "アンコール",
  "artist": "YOASOBI",
  "guide": "ABXBMAP--IU",
  "noguide": "wUk9wrhXjgs",
  "yomi": "あんこーる",
  "seconds": 287
 },
 {
  "title": "怪物",
  "artist": "YOASOBI",
  "guide": "ay0pbKL7_FM",
  "noguide": "0ClnV9X_tBU",
  "yomi": "かいぶつ",
  "seconds": 211
 },
 {
  "title": "群青",
  "artist": "YOASOBI",
  "guide": "T_adYXvb4HM",
  "noguide": "ufMVAawn5q4",
  "yomi": "ぐんじょう",
  "seconds": 258
 },
 {
  "title": "咲き誇れ",
  "artist": "YOASOBI",
  "guide": "ID9AcpYdczM",
  "noguide": "yoQOBLdnFQQ",
  "yomi": "さきほこれ",
  "seconds": 254
 },
 {
  "title": "三原色",
  "artist": "YOASOBI",
  "guide": "ivGJqC6327o",
  "noguide": "ITSU9CNc7EI",
  "yomi": "さんげんしょく",
  "seconds": 222
 },
 {
  "title": "祝福",
  "artist": "YOASOBI",
  "guide": "MeF1qTmQZzc",
  "noguide": "tq_mjaYFjUo",
  "yomi": "しゅくふく",
  "seconds": 201
 },
 {
  "title": "セブンティーン",
  "artist": "YOASOBI",
  "guide": "VK7lDgkecCo",
  "noguide": "qGFnSbDBm7Q",
  "yomi": "せぶんてぃーん",
  "seconds": 202
 },
 {
  "title": "大正浪漫",
  "artist": "YOASOBI",
  "guide": "MxXzGpYC5Ik",
  "noguide": "M3BqisZPT24",
  "yomi": "たいしょうろうまん",
  "seconds": 170
 },
 {
  "title": "たぶん",
  "artist": "YOASOBI",
  "guide": "TIA8u4S1fvM",
  "noguide": "HLksy0EwOkE",
  "yomi": "たぶん",
  "seconds": 267
 },
 {
  "title": "ツバメ",
  "artist": "YOASOBI",
  "guide": "WMRxz2kpX5o",
  "noguide": "MDf0UEEJKr4",
  "yomi": "つばめ",
  "seconds": 220
 },
 {
  "title": "ハルカ",
  "artist": "YOASOBI",
  "guide": "PC0wEpzJKPU",
  "noguide": "CeATNfGdgk8",
  "yomi": "はるか",
  "seconds": 245
 },
 {
  "title": "ハルジオン",
  "artist": "YOASOBI",
  "guide": "lO1VePyUHl4",
  "noguide": "bFaVP-KZnqU",
  "yomi": "はるじおん",
  "seconds": 201
 },
 {
  "title": "舞台に立って",
  "artist": "YOASOBI",
  "guide": "m873EIgGswc",
  "noguide": "g34cF9xCdww",
  "yomi": "ぶたいにたって",
  "seconds": 221
 },
 {
  "title": "ミスター",
  "artist": "YOASOBI",
  "guide": "pJWea6Zwhkk",
  "noguide": "xPKNLl9kSLE",
  "yomi": "みすたー",
  "seconds": 187
 },
 {
  "title": "もう少しだけ",
  "artist": "YOASOBI",
  "guide": "up2YIQCvgJE",
  "noguide": "FoZRb5A7TOI",
  "yomi": "もうすこしだけ",
  "seconds": 222
 },
 {
  "title": "モノトーン",
  "artist": "YOASOBI",
  "guide": "wa90rD1VhcU",
  "noguide": "gZBJyuN9VTk",
  "yomi": "ものとーん",
  "seconds": 221
 },
 {
  "title": "優しい彗星",
  "artist": "YOASOBI",
  "guide": "9HSN9Qps2PQ",
  "noguide": "sZaNeaV7nrM",
  "yomi": "やさしいすいせい",
  "seconds": 234
 },
 {
  "title": "夜に駆ける",
  "artist": "YOASOBI",
  "guide": "1ZWHwwtxB3s",
  "noguide": "5XOsrK5zOMY",
  "yomi": "よるにかける",
  "seconds": 269
 }
];
