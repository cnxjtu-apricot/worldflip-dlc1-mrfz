'use strict'
// A row is written in native 15×16 coordinates. Back-view shoulders and
// hairstyles are new cels; the very top keeps the small source's ear/hat
// silhouette, reversed to retain anatomical left and right. Never mirror a face.
// Every design supplies hair (h), its shadow (s), rim (l), jacket (j),
// trim (t), insignia (a). The final letters are free accent inks.
const designs={
 'Castle-3':[0,'a1937e 554947 cfbea7 333643 867767 efab40 d93541 211d30',[
  '.....kkkkk','....kthhhsk','...kkhlltjk','..krshttssk','..kkrhhjjsk','....kthttsk',
  '....ktjjjsk','...kthttthsk','..kssjtttjjsk','.ksrshssshtsrsk','.kjsjjtaatjjsjk',
  '.kjxjxjjjjxjxjk','.kxjxxkjkxxjxk','..kxxkkxkkxxk','...kk.....kk']],
 '夜刀':[4,'8c6073 65435c b98896 232035 2667ac 21adf4 353148 9a93ab',[
  'kkshhllhshhhk','ksshhlhsrshhk','kskssshxxshsk','khkslhhlhhssk','khkshsshhssk',
  'ksksshsshshk','khkskssttkk','kskkxjajjjxk','.ks.kjkkkjk','.....kk.kk']],
 '黑角':[4,'ffeaca dcba9c fff9e6 232035 2667ac 21adf4 171627 565268',[
  '.khhlhhhlhhhlk','..klhshhshlhk','.khrshshhlshrk','.kahsshsshhak',
  '..ktkhhshsktk','..kkjttxxtjkk','...kttxjjttk','...kakjxjkak','....kjkkkjk','.....kk.kk']],
 '巡林者':[0,'f8e6dc d7bdc0 fffaf0 353148 2852bd 21adf4 3c83ee 9f859c',[
  '','...kk..kk','...khkkhlkk','..khlllhllhkk','...khhlhlhllk','...khlhlhlhhk',
  '...khhlshlhhk','..kkshhshhshk','kkkrtsshsstkk','karrahtrrrtk',
  '.kktkkatrajjk','.khkkjtjjjklk','..kshhjhjskk','...ksshkkhk','....kkk']],
 '12F':[4,'fffbed e8bd96 fff2d1 353148 ffffff 33f9e7 b77959 484257',[
  '...klhlhlhlk','kkkhlhlhlhlhkkk','.krkllhhllskrk','ksrksllhllskrsk',
  '.ksksslslssksk','..kkkjsssjkkk','....kjjtjjk','...kthjsjhtkk',
  '....kjkkksllsk','.....kk.kk.kssk','............kkk']],
 '香草':[4,'f4cd89 dca467 fff2bb 495d62 728b83 31c4dc 2c545c 73aca1',[
  '.kkhlllhlhhkk','kskhhhhhlhhsksk','.kshhhlhhhshsk',
  '.kshlshshhssk','..kshhssshhsk','..kssjshssjsk',
  '.kxkjttattjk','krxktkjjjktk','krxkkjkkkjk','.rrk.kk.kk','.kk']],
 '翎羽':[4,'80513b 56393a a18075 242036 484350 fda638 bdb3b4 f5eee6',[
  '...ksktktxrtjk','..khhkjktxrkjk','.klhshhskkjkkk','.khhhshhhsshtk',
  '.kslhshhhshhtk','.kkshsshsshkkk','.ktktjxrxtkttk','.ktjkjtttktjtk',
  'ktjktjkkkjtkjtk','ktk..kk.kk..ktk','kk...........kk']],
 '玫兰莎':[4,'60416b 492b54 815a83 242036 403951 ae2353 36203e f59c92',[
  '..khhllhlhhhk','..khhlhhhlhsk','..kshhhlshhsk','..khlhhhhhlhk',
  '.khlshhlhhshhk','.khhshhhshshsk','khhshshshhshshk','kskhhsshhskskhk',
  '.kkkjskskjkk.k','.....kk.kk']],
 '卡缇':[4,'e9baaa c78e8d ffe8ca fff7e9 28528e 3a86cf 99647a 403951',[
  '..kssllhlhhsk','.kktttttttttkk','.khshlhhllhshk','.kshhhhhlhhhsk',
  '.ksshhlhhhsrsk','khhskhsrshkshhk','khrktjtttjtkrsk','.kkkxkjjjkxhkk',
  '....kxkkkxkkshk','.....kk.kk.khhk','............kkk']],
 '米格鲁':[4,'eb7143 c74032 fbab64 49415a ffc375 79abe3 aa213f 802738',[
  'khhkhllhlhlkhhk','ksrkhhhllhhkrsk','kskhhslhhshhksk','.kkhsshshhshkk',
  '..kshhshhsssk','...kkshtshkk','....kjjtjjk','..kkajjjjjak',
  '.khskjkkkjk','.kkhkkk.kk','..kk']],
 '安德切尔':[5,'f9f5f4 bcb9db ffffff 242036 403951 ffc93f e2dce8 8986b7',[
  '..krrhhlhhhhk','..kshhhhllhhsk','.kkhhrshhhrrsk','.kksrrhhrrskk',
  '..kkhssrshkk','...kjjtttjk','..ktxktttkxtk',
  '....kjkkkjk','.....kk.kk']],
 '炎熔':[4,'9c578e 703779 d37dac 302b40 49415a a63e68 362438 d5c4d6',[
  'khkxhlhhhlhxkhk','khkkhhhhhlhkkhk','kskhshllhhhsksk','.kkhhshhshhhkk',
  '..ksshhshhssk','..krksshsskrk','...kjtjajtjk','...ktkjjjktk',
  '....kjkkkjk','.....kk.kk']],
 '芙蓉':[4,'a17bce 7352a8 d0a0e9 302b40 79abe3 ffe783 516ca2 a3d8fe',[
  'khkshllhlhhskhk','kskkhhhlhhhkksk','.kkhlshlhshhkk',
  '..khhhlhhhhlk','..kshhshhhssk','..ksksshsskhk','...kxtjjjtxk',
  '..kkxkxtrxjk','..kakjkkkjk','..kk.kk.kk']],
 '夜烟':[5,'bfa9a7 866f79 e9d7cc 302c44 6a1735 ab133e 48435c 211d30',[
  '...krttkkjkkrrk','..kkjhhlhhlrkk','..kshhlshhlsk','..kkshhhshhsk',
  '..kskkshsskak','..kshkjjtjjk','.khkkktjxtjk','.khskjkkkjk','..kk.kk.kk']],
 '远山':[4,'f3e4de dcbfc1 fffaf2 302c44 87213d efab40 be919d 592136',[
  '..klhhllhhhlk','..khhlhlhhllk','..khhhhlhshhk','.khhhlhhhlhhhk',
  'khkhhshhshhhkhk','.ksksshhssksk','.khsktshstkshk','kshktxtatxtkhsk',
  '.khkkjkkkjkkhk','..k..kk.kk..k']],
 '杰西卡':[4,'596381 38435f 96a0c1 302c44 48545b efab40 8c294f 211d30',[
  'ksrhhlhhlhlhrsk','ktkhhlhhshhhktk','kjkhhhshssshkjk',
  'ktkshshhhshsktk','.kkhshshhshkk','..kkshhssskk','..kskttxatk',
  '.khkkjtjtjjk','.kskkjkkkjk','.ksk.kk.kk','..k']],
 '流星':[4,'534553 383342 766255 4d4544 baaa96 a63c52 ffffff 302c44',[
  '..khhhlhlhhhrk','..khhhshlhhhrk','..khhshhhshhkk',
  '..kshhshhshhk','..klkhhshhshk','..khhksahsskk','..kshkjjjtjjk',
  '..khhksjtxjk','...kkxkkkxk','.....kk.kk']],
 '白雪':[4,'eff4fc c5d2e8 ffffff 302c44 48435c 9bbdee 211d30 696780',[
  '..khllhlhhlhk','..kslhhhhlhhk','..khhhlhhhshk','..kshhshhhlhk',
  '..kkhhhlshhsk','.khkkshhhskk','.khkxjtjtjxk','.khkkjrjrjjk',
  '.kskkjkkkjk','.kk..kk.kk','..k']],
 '砾':[4,'f4ae99 d98278 ffca99 563c42 ffffff 82adaf c26662 e39775',[
  '..khhhllhhlhk','.khhlhhlhhlhhk','.khshhhlhshhsk','khshhlhshhhshk',
  '.khhrshhshhkk','kshhkkrlhlktk','khhsktttttttk','kshkjktatkjk',
  '.kk.kjkkkjk','.....kk.kk']],
 '白面鸮':[5,'e6e7f3 a7aecb f2f0f6 42485b fffafc e67038 616080 9594a9',[
  '.khhlhhlhlhhsk','.khhshhhhlhhsk','.khshhlhshhlhk','.khhshhhhlhhsk',
  '.khshsslhshshk','..kshshstshsk','.kshjktatkjhsk','.ksskjkkkjkssk','..kk.kk.kk.kk']],
 '凛冬':[4,'846261 573f47 c0acac 211d30 302c44 e81944 951a42 434158',[
  '..khhhlhhhhhk','..khhshhhlhsk','..khhshlhhshk','.kshrhshhlshhk',
  '.khhrhhhhshhsk','.kshahshhssshk','.khhsshhshhssk','ksrhkkshsrkhssk',
  'ksrkjxkkkxjkssk','.kk..kk.kk..kk']],
 '德克萨斯':[4,'48465b 2c2d43 827e88 221e3a 414451 efab40 282939 343446',[
  '..khhhlhhhhlk','.kshhlhhhlhhsk','.kshhhshhhhshk','.khhlhhshhshhk',
  '.khshhhhlshshk','.khhhshshhhssk','.khhsshshshhsk','.ksskshsaskssk',
  '.ksskjkkkjkssk','..kk.kk.kk.kk']],
 '芙兰卡':[4,'b7775c 8e4d43 dab7a9 353846 54566a f89534 542f3a 414157',[
  '..khhlhhhlhhk','.kshhlhhlhhssk','.khhhhlhshhshk','.khhshhhhlhhsk',
  '.khlhshhshhshk','.khhshhlshhssk','.kshhshshshhsk','.kshkkshsktshk',
  '.ksrkjkkkjkrsk','..kk.kk.kk.kk']],
 '因陀罗':[4,'f5f3ea c3b9aa faf6f2 434449 262732 d8bc89 726765 363441',[
  '..khhlhhllhhk','..khrhlhhhrhk','..khhrhhhrhhk','.kshhshlhshhsk',
  'kshshhhshhhshsk','.ksskhshshkssk','krskjtjajtjksrk','.kkkxkjjjkxkkk',
  '...kjkkkkkjk','.....kk.kk']],
 '拉普兰德':[4,'edeceb b3b1b6 ffffff 393845 211d30 9594a9 6c7176 302d3f',[
  '..khlhhhlhlhk','.kshlhhhslhhsk','.khhhhlhhhhlhk','.khslhshhshhhk',
  '.kshhhlshshhsk','khsshshhhshsshk','ksrshshshshsrsk',
  '.ksrkhshshkrsk','..kkjjkkkjjkk','.....kk.kk']],
 '能天使':[3,'a14a65 712646 f2bec6 373043 481d36 ffdf80 e42c41 f8f1c6',[
  '...kshhhlhsk','..khhlhlhhhrk','.khhhshhhlhhsk','.krhhshhhhhssk',
  'kakhhshhshshkak','kxakshhshhskaxk','kaxkkskrrkkkxak','.kakajrtrjakak',
  'kakkrkxtxkrkkak','.k..kjkkkjk..k','.....kk.kk']],
 '推进之王':[4,'d6af69 9c6739 fff2c2 433843 ffffff efab40 603e31 736061',[
  '.khlhlhhlhhlsk','.khhhhlhlhshsk','.khhshhshhlhsk','.kshhlhlhhshsk',
  '..kshhshhshhk','..khtshashhtk','..kstthhstttk','..kshkhhskjk',
  '..kskjkkkjk','...k.kk.kk']],
 '伊芙利特':[4,'f2ddad c89f76 fffce8 211d30 e8dccb ff5a21 302c44 756474',[
  '.kjrshlhhlhsrjk','kjrrlhhhhlhrrjk','khhshhhlhshhshk','klskhhshhshkhlk',
  'kssshhshhhssssk','.kkkrssshsrkkk','...kxjtttjxk','...ktkjajktk',
  '....kjkkkjk','.....kk.kk']],
 '艾雅法拉':[4,'b68172 815550 f1bbad 704e54 ffffff d77f9a d4d5e8 5e4040',[
  'khshlhlhlhlhshk','khhlhhhlhhhlhhk','ksshhhlhshhhssk','kshslhshhhhlhsk',
  'kxkhhlhlhshhkxk','.khshhhshhhshk','khhsshlhshhshhk','kshktkhhhktkhsk',
  'kxk.kjkkkjk.kxk','.k...kk.kk...k']],
 '安洁莉娜':[4,'b37860 79404a ffd1ad 392c3b 31c4dc f13036 e1d4d4 552a3c',[
  'khhshhlhhhlshhk','kshhsshhlhshhsk','.kahhlhshlhhak','khhshhhhlhhshhk',
  'kshkshsshshkhsk','khskktshstkkshk','khskjrrtrrjkshk','kshkxkjjjkxkhsk',
  'ksk.kjkkkjk.ksk','.k...kk.kk...k']]
}
module.exports=function rearView({name,source,body}){
 if(!designs[name])return require('./storyboards').back({name,source,body})
 const [offset,colors,rows]=designs[name]
 const palette={k:'#000000'}
 colors.split(' ').forEach((c,i)=>palette['hsljtarx'[i]]='#'+c)
 source.layers.forEach((l,i)=>{
   const part=source.frames[0].cels[i]
   if(l.visible&&part)part.each((x,y,c)=>{if(y<offset)body.px(14-x,y,c)})
 })
 body.stamp(0,offset,rows,palette)
 if(body.lost)throw Error('背身图超出原始像素格 '+name)
}
