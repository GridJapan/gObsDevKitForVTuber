// make_songs.py が書く。歌っちゃ王の曲（ガイドあり・ガイドなしの動画 ID）
const SONGS_ARTIST = "米津玄師";
const SONGS = [
 {
  "title": "1991",
  "artist": "米津玄師",
  "guide": "z2lwFzGMchU",
  "noguide": "rjdivvZFFxU",
  "yomi": "1991",
  "seconds": 227
 },
 {
  "title": "Azalea",
  "artist": "米津玄師",
  "guide": "C6JeaM5GZsM",
  "noguide": "T1mpN09TdJE",
  "yomi": "Azalea",
  "seconds": 210
 },
 {
  "title": "BOW AND ARROW",
  "artist": "米津玄師",
  "guide": "1JGgIQivLVo",
  "noguide": "0joUj9IDhMc",
  "yomi": "BOW AND ARROW",
  "seconds": 179
 },
 {
  "title": "Flamingo",
  "artist": "米津玄師",
  "guide": "wH1usESYjAU",
  "noguide": "B-s72SnN5dA",
  "yomi": "Flamingo",
  "seconds": 202
 },
 {
  "title": "IRIS OUT",
  "artist": "米津玄師",
  "guide": "0n8up3O2hbs",
  "noguide": "wHmwx3igMZQ",
  "yomi": "IRIS OUT",
  "seconds": 150
 },
 {
  "title": "KICK BACK",
  "artist": "米津玄師",
  "guide": "pF_2tI83A3o",
  "noguide": "rCB2giJderw",
  "yomi": "KICK BACK",
  "seconds": 202
 },
 {
  "title": "LADY",
  "artist": "米津玄師",
  "guide": "mEBjT1_a-cM",
  "noguide": "ScYOZORp8Mo",
  "yomi": "LADY",
  "seconds": 211
 },
 {
  "title": "LOSER",
  "artist": "米津玄師",
  "guide": "-lEnwSZ5TFA",
  "noguide": "1Pix4pLrjAY",
  "yomi": "LOSER",
  "seconds": 243
 },
 {
  "title": "Lemon",
  "artist": "米津玄師",
  "guide": "MM-H6JlXDvw",
  "noguide": "flfn21T3lP8",
  "yomi": "Lemon",
  "seconds": 262
 },
 {
  "title": "MAD HEAD LOVE",
  "artist": "米津玄師",
  "guide": "-Xmvg5Smim4",
  "noguide": "3RyXVA3nxY4",
  "yomi": "MAD HEAD LOVE",
  "seconds": 224
 },
 {
  "title": "POP SONG",
  "artist": "米津玄師",
  "guide": "nQLg_dEXmok",
  "noguide": "3jxrjKzrmw0",
  "yomi": "POP SONG",
  "seconds": 202
 },
 {
  "title": "Pale Blue",
  "artist": "米津玄師",
  "guide": "nbz5qPc3TyM",
  "noguide": "DnO-7rE8aqc",
  "yomi": "Pale Blue",
  "seconds": 304
 },
 {
  "title": "Plazma",
  "artist": "米津玄師",
  "guide": "Ht87bvxOciU",
  "noguide": "qSe-b2GNqF4",
  "yomi": "Plazma",
  "seconds": 194
 },
 {
  "title": "orion",
  "artist": "米津玄師",
  "guide": "IqZ9qdVPxJU",
  "noguide": "exb90JBiVJM",
  "yomi": "orion",
  "seconds": 284
 },
 {
  "title": "アイネクライネ",
  "artist": "米津玄師",
  "guide": "FyjaHw8orD8",
  "noguide": "nD6krQL289k",
  "yomi": "あいねくらいね",
  "seconds": 299
 },
 {
  "title": "馬と鹿",
  "artist": "米津玄師",
  "guide": "SEittrQko3Y",
  "noguide": "cy_NASt8E4M",
  "yomi": "うまとしか",
  "seconds": 280
 },
 {
  "title": "海の幽霊",
  "artist": "米津玄師",
  "guide": "HfBx2Zf3lLg",
  "noguide": "iquCqf_hinY",
  "yomi": "うみのゆうれい",
  "seconds": 244
 },
 {
  "title": "M八七",
  "artist": "米津玄師",
  "guide": "mQ1jQwOhtRc",
  "noguide": "K4t4lg0L7J4",
  "yomi": "えむはちじゅうなな",
  "seconds": 273
 },
 {
  "title": "がらくた",
  "artist": "米津玄師",
  "guide": "O9_Sz2JjPHY",
  "noguide": "etJY7IlZJRc",
  "yomi": "がらくた",
  "seconds": 258
 },
 {
  "title": "烏",
  "artist": "米津玄師",
  "guide": "r-peGL5OQYE",
  "noguide": "hWemJXOO8Ys",
  "yomi": "からす",
  "seconds": 249
 },
 {
  "title": "感電",
  "artist": "米津玄師",
  "guide": "uXHJwBze9uE",
  "noguide": "l_ug2WDSZPY",
  "yomi": "かんでん",
  "seconds": 267
 },
 {
  "title": "ゴーゴー幽霊船",
  "artist": "米津玄師",
  "guide": "HeAY3Qs-kDM",
  "noguide": "thEQygmFSxk",
  "yomi": "ごーごーゆうれいせん",
  "seconds": 230
 },
 {
  "title": "さよーならまたいつか！",
  "artist": "米津玄師",
  "guide": "j81-t5rNlj8",
  "noguide": "hgJEFNcS7Xo",
  "yomi": "さよーならまたいつか！",
  "seconds": 210
 },
 {
  "title": "死神",
  "artist": "米津玄師",
  "guide": "EqZ05wjQKMQ",
  "noguide": "U9o_5K_7Cz8",
  "yomi": "しにがみ",
  "seconds": 184
 },
 {
  "title": "春雷",
  "artist": "米津玄師",
  "guide": "BJhjGiobWkk",
  "noguide": "GlR31iuQnZY",
  "yomi": "しゅんらい",
  "seconds": 288
 },
 {
  "title": "地球儀",
  "artist": "米津玄師",
  "guide": "mK0pfuBpul0",
  "noguide": "V8qb3foNQOM",
  "yomi": "ちきゅうぎ",
  "seconds": 277
 },
 {
  "title": "月を見ていた",
  "artist": "米津玄師",
  "guide": "cLzCKyA0sZs",
  "noguide": "B04XXJfSrrc",
  "yomi": "つきをみていた",
  "seconds": 265
 },
 {
  "title": "ドーナツホール (COVER)",
  "artist": "米津玄師",
  "guide": "BiaSxqxFO5g",
  "noguide": "XXCoxIxEYqM",
  "yomi": "どーなつほーる (COVER)",
  "seconds": 207
 },
 {
  "title": "灰色と青（+ 菅田将暉）",
  "artist": "米津玄師",
  "guide": "YW_1RDtJ-dQ",
  "noguide": "a2LWEtaFD4U",
  "yomi": "はいいろとあお（+ すがたしょうき）",
  "seconds": 336
 },
 {
  "title": "パプリカ",
  "artist": "米津玄師",
  "guide": "idKgH7c59co",
  "noguide": "6KXAAkh5JcU",
  "yomi": "ぱぷりか",
  "seconds": 205
 },
 {
  "title": "ピースサイン",
  "artist": "米津玄師",
  "guide": "2_TjIHO1044",
  "noguide": "FP8nmYJOkM8",
  "yomi": "ぴーすさいん",
  "seconds": 246
 },
 {
  "title": "毎日",
  "artist": "米津玄師",
  "guide": "KC-gt5kFpoI",
  "noguide": "Nfa0N5PyndM",
  "yomi": "まいにち",
  "seconds": 192
 },
 {
  "title": "メランコリーキッチン",
  "artist": "米津玄師",
  "guide": "bXs5OdNvFhg",
  "noguide": "kYrfzoUZEkg",
  "yomi": "めらんこりーきっちん",
  "seconds": 227
 },
 {
  "title": "夜鷹",
  "artist": "米津玄師",
  "guide": "5f9Sto0CpaA",
  "noguide": "NlktUAhwyh4",
  "yomi": "よたか",
  "seconds": 201
 }
];
