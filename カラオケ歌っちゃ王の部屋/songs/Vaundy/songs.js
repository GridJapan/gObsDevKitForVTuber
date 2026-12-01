// make_songs.py が書く。歌っちゃ王の曲（ガイドあり・ガイドなしの動画 ID）
const SONGS_ARTIST = "Vaundy";
const SONGS = [
 {
  "title": "踊り子",
  "artist": "Vaundy",
  "guide": "lFKHTOEYffY",
  "noguide": "pBto_hEuhC8",
  "yomi": "おどりこ",
  "seconds": 231
 },
 {
  "title": "怪獣の花唄",
  "artist": "Vaundy",
  "guide": "-SfzSPVvK8I",
  "noguide": "DIDDqkR1FPc",
  "yomi": "かいじゅうのはなうた",
  "seconds": 229
 },
 {
  "title": "かげろう",
  "artist": "Vaundy",
  "guide": "YLkykdlhU14",
  "noguide": "yDHRhrqAAx4",
  "yomi": "かげろう",
  "seconds": 271
 },
 {
  "title": "恋風邪にのせて",
  "artist": "Vaundy",
  "guide": "pp9lofnNflQ",
  "noguide": "WfpPK2ZchTQ",
  "yomi": "こいかぜにのせて",
  "seconds": 256
 },
 {
  "title": "再会",
  "artist": "Vaundy",
  "guide": "XU4ID5zEY14",
  "noguide": "vdXQTpX0iig",
  "yomi": "さいかい",
  "seconds": 261
 },
 {
  "title": "常熱",
  "artist": "Vaundy",
  "guide": "9d4pPkvUy2E",
  "noguide": "cAuNlC_xAt4",
  "yomi": "じょうねつ",
  "seconds": 243
 },
 {
  "title": "しわあわせ",
  "artist": "Vaundy",
  "guide": "Eal7zHXN6Gc",
  "noguide": "j-Sxo6gEvXU",
  "yomi": "しわあわせ",
  "seconds": 279
 },
 {
  "title": "世界の秘密",
  "artist": "Vaundy",
  "guide": "gqWTz4Kzm6E",
  "noguide": "jA-sBFdRWBs",
  "yomi": "せかいのひみつ",
  "seconds": 228
 },
 {
  "title": "そんなbitterな話",
  "artist": "Vaundy",
  "guide": "IRs0NF481mc",
  "noguide": "RTzEqXMc2mg",
  "yomi": "そんなびたーなはなし",
  "seconds": 281
 },
 {
  "title": "タイムパラドックス",
  "artist": "Vaundy",
  "guide": "XFr1lH9ATCc",
  "noguide": "MDh2LP50v6g",
  "yomi": "たいむぱらどっくす",
  "seconds": 232
 },
 {
  "title": "CHAINSAW BLOOD",
  "artist": "Vaundy",
  "guide": "OSNjn5goe_s",
  "noguide": "AbBVDH7pfDo",
  "yomi": "ちぇーんそーぶらっど",
  "seconds": 204
 },
 {
  "title": "東京フラッシュ",
  "artist": "Vaundy",
  "guide": "ByDdpwo0dlw",
  "noguide": "KUWFJc9Lh7I",
  "yomi": "とうきょうふらっしゅ",
  "seconds": 260
 },
 {
  "title": "Tokimeki",
  "artist": "Vaundy",
  "guide": "HEfxIcxqSU4",
  "noguide": "smLAnCnUNp8",
  "yomi": "ときめき",
  "seconds": 217
 },
 {
  "title": "トドメの一撃",
  "artist": "Vaundy",
  "guide": "OP21jS37MZY",
  "noguide": "6FV29YC-QIo",
  "yomi": "とどめのいちげき",
  "seconds": 318
 },
 {
  "title": "飛ぶ時",
  "artist": "Vaundy",
  "guide": "FPsSB7jDdLs",
  "noguide": "WMcFJNIMLng",
  "yomi": "とぶとき",
  "seconds": 254
 },
 {
  "title": "泣き地蔵",
  "artist": "Vaundy",
  "guide": "lNBsbe0i1jI",
  "noguide": "gtvgwLm4RqI",
  "yomi": "なきじぞう",
  "seconds": 153
 },
 {
  "title": "napori",
  "artist": "Vaundy",
  "guide": "2SgYznYoiOc",
  "noguide": "nQ0CACXqylE",
  "yomi": "なぽり",
  "seconds": 198
 },
 {
  "title": "走れSAKAMOTO",
  "artist": "Vaundy",
  "guide": "WTWeWzJUigc",
  "noguide": "IlE4kTJjdjk",
  "yomi": "はしれさかもと",
  "seconds": 213
 },
 {
  "title": "裸の勇者",
  "artist": "Vaundy",
  "guide": "GSuYKZsBd-0",
  "noguide": "E4cB0nW0EPU",
  "yomi": "はだかのゆうしゃ",
  "seconds": 205
 },
 {
  "title": "花占い",
  "artist": "Vaundy",
  "guide": "-JVt8BsPBXw",
  "noguide": "WDTgxc6DYZY",
  "yomi": "はなうらない",
  "seconds": 218
 },
 {
  "title": "風神",
  "artist": "Vaundy",
  "guide": "WjHFW8ny-74",
  "noguide": "hP8gnAVWTgM",
  "yomi": "ふうじん",
  "seconds": 238
 },
 {
  "title": "不可幸力",
  "artist": "Vaundy",
  "guide": "vBqW-HqqJUE",
  "noguide": "GnqFc1Ui-rg",
  "yomi": "ふかこうりょく",
  "seconds": 202
 },
 {
  "title": "僕にはどうしてわかるんだろう",
  "artist": "Vaundy",
  "guide": "mmQBtSlGqKo",
  "noguide": "hBmJ5OovPtU",
  "yomi": "ぼくにはどうしてわかるんだろう",
  "seconds": 268
 },
 {
  "title": "ホムンクルス",
  "artist": "Vaundy",
  "guide": "YTVs-E_p02w",
  "noguide": "OALeLRhfatk",
  "yomi": "ほむんくるす",
  "seconds": 238
 },
 {
  "title": "まぶた",
  "artist": "Vaundy",
  "guide": "2R9ViydX_jc",
  "noguide": "_R8_ZkWeX8E",
  "yomi": "まぶた",
  "seconds": 258
 }
];
