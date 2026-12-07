# baby-entertainment

## Purpose

涓哄闀挎彁渚涚函鏈湴鐨勫辜鍎垮ū涔愪腑蹇冿細涓诲３鎮诞鐞冭繘鍏ョ鐞嗕笌鏇插簱锛屽啀杩涘叆鏋佺畝鍏ㄥ睆瑙︽帶鎾仠鐣岄潰锛岄伩鍏嶅疂瀹濊交鏄撻€€鍑哄苟淇濇寔鑷冲皯涓€棣栧彲鐢ㄩ煶棰戙€?

## Requirements

### Requirement: 涓诲３ SHALL 灞曠ず骞煎効濞变箰 EdgeDock 鍏ュ彛鐞?
On Android/iOS in portrait, while the home shell is showing, the client MUST show a draggable EdgeDock ball for the baby entertainment center using the shared EdgeDock shell and a dedicated occupancy id that resolves against other registered balls. The ball MUST NOT appear on Web or in landscape. Interactive tap MUST open the entertainment management screen.

鍦?Android/iOS 绔栧睆涓诲３涓婏紝瀹㈡埛绔?MUST 灞曠ず鍙嫋鎷界殑骞煎効濞变箰 EdgeDock 鐞冿紝浣跨敤鍏变韩澹充笌鐙珛 occupancy id 骞朵笌鍏跺畠宸叉敞鍐岀悆瑙ｅ啿绐侊紱Web 涓庢í灞?MUST NOT 灞曠ず锛涗氦浜掔偣鎸?MUST 鎵撳紑濞变箰绠＄悊椤点€?
#### Scenario: 绔栧睆涓诲３鍙

- **WHEN** 鐢ㄦ埛鍦?Android 鎴?iOS 绔栧睆涓斾富澹冲彲瑙?- **THEN** 瀹㈡埛绔?MUST 灞曠ず骞煎効濞变箰 EdgeDock 鐞?
#### Scenario: Web 涓庢í灞忎笉灞曠ず

- **WHEN** 杩愯浜?Web锛屾垨璁惧涓烘í灞?- **THEN** 瀹㈡埛绔?MUST NOT 灞曠ず璇ュ叆鍙ｇ悆

#### Scenario: 鐐规寜杩涘叆绠＄悊椤?
- **WHEN** 鐢ㄦ埛瀵瑰ū涔愮悆瀹屾垚 interactive 鐐规寜
- **THEN** 瀹㈡埛绔?MUST 鎵撳紑骞煎効濞变箰绠＄悊椤?
#### Scenario: 涓庡箍鍦虹悆瑙ｅ啿绐?
- **WHEN** 濞变箰鐞冧笌骞垮満鐞冿紙鎴栧叾瀹冨凡娉ㄥ唽鐞冿級鍚屾椂娉ㄥ唽涓旀澗鎵嬭惤鐐归噸鍙?- **THEN** 濞变箰鐞冩渶缁?placement MUST 缁?occupancy 瑙ｆ瀽鍚庝笉涓庡叾瀹冪悆閲嶅彔

### Requirement: 绠＄悊椤?MUST 鎻愪緵鏇插簱銆佹挱鏀惧亸濂姐€侀鑹蹭笌杩涘叆濞变箰鍏ュ彛

The entertainment management screen MUST let the user view the playable library, toggle play mode between sequential loop and shuffle, toggle auto-play-next-on-complete, set the entertainment background color, and navigate to the entertainment play screen.

绠＄悊椤?MUST 灞曠ず鍙敤鏇插簱锛屽苟 MUST 鎻愪緵椤哄簭寰幆/闅忔満鎾斁妯″紡銆佹挱瀹岃嚜鍔ㄤ笅涓€棣栧紑鍏炽€佸ū涔愯儗鏅壊璁剧疆锛屼互鍙婅繘鍏ュū涔愮晫闈㈢殑鍏ュ彛銆?
#### Scenario: 绠＄悊椤垫牳蹇冩帶浠?
- **WHEN** 鐢ㄦ埛鎵撳紑骞煎効濞变箰绠＄悊椤?- **THEN** 椤甸潰 MUST 灞曠ず鏇插簱鍒楄〃銆佹挱鏀炬ā寮忋€佽嚜鍔ㄤ笅涓€棣栥€佸ū涔愯壊璁剧疆涓庤繘鍏ュū涔愮晫闈㈡寜閽?

### Requirement: 鏇插簱 MUST 鍚堝苟鍐呯疆涓庤嚜瀹氫箟涓斿唴缃彲绂佺敤銆佽嚜瀹氫箟鍙垹

The playable library MUST include bundled `assets/mp3` tracks (each MAY be disabled without deleting the asset) and user custom tracks. Custom tracks MUST be removable. Newly imported or recorded custom tracks MUST append to the end of the library order.

鏇插簱 MUST 鍖呭惈鍐呯疆 `assets/mp3` 鏇茬洰锛堝彲绂佺敤銆佷笉寰楀垹闄よ祫婧愬寘鏂囦欢锛変笌鐢ㄦ埛鑷畾涔夋洸锛涜嚜瀹氫箟鏇?MUST 鍙垹闄わ紱鏂板鍏ユ垨鏂板綍闊?MUST 杩藉姞鍒伴槦灏俱€?
#### Scenario: 鍐呯疆鏇查粯璁ゅ彲鐢?
- **WHEN** 棣栨瀹夎涓旀棤鐢ㄦ埛鏀瑰姩
- **THEN** 鏇插簱 MUST 鑷冲皯鍖呭惈 `assets/mp3` 鍐呭凡澹版槑鐨勫唴缃洸涓旈粯璁ゅ惎鐢?
#### Scenario: 绂佺敤鍐呯疆鏇?
- **WHEN** 鐢ㄦ埛绂佺敤涓€棣栧唴缃洸涓斾笉浼氬鑷寸┖鏇插簱
- **THEN** 璇ユ洸 MUST 浠庡彲鎾斁闆嗗悎涓帓闄や笖 MUST 浠嶅彲鍦ㄧ鐞嗛〉閲嶆柊鍚敤

#### Scenario: 鍒犻櫎鑷畾涔夋洸

- **WHEN** 鐢ㄦ埛鍒犻櫎涓€棣栬嚜瀹氫箟鏇蹭笖涓嶄細瀵艰嚧绌烘洸搴?- **THEN** 瀹㈡埛绔?MUST 绉婚櫎鍏跺厓鏁版嵁涓庢湰鍦版枃浠讹紝涓旇鏇?MUST 涓嶅啀鍑虹幇鍦ㄥ彲鎾斁闆嗗悎涓?
#### Scenario: 鏂拌嚜瀹氫箟鏇查槦灏?
- **WHEN** 鐢ㄦ埛鎴愬姛瀵煎叆鎴栧綍闊充繚瀛樹竴棣栬嚜瀹氫箟鏇?- **THEN** 璇ユ洸 MUST 鍑虹幇鍦ㄦ洸搴撻『搴忕殑闃熷熬

### Requirement: 瀹㈡埛绔?MUST 鎷掔粷瀵艰嚧绌烘洸搴撶殑绂佺敤鎴栧垹闄?
Before disabling a bundled track or deleting a custom track, the client MUST reject the action when it would leave zero enabled playable tracks, and MUST inform the user that at least one track must remain.

绂佺敤鍐呯疆鎴栧垹闄よ嚜瀹氫箟鍓嶏紝鑻ュ皢瀵艰嚧鍙挱鏀炬洸鏁颁负 0锛屽鎴风 MUST 鎷掔粷璇ユ搷浣滃苟 MUST 鎻愮ず鑷冲皯淇濈暀涓€棣栥€?
#### Scenario: 鎷掔粷绂佺敤鏈€鍚庝竴棣?
- **WHEN** 浠呭墿涓€棣栧惎鐢ㄦ洸涓旂敤鎴峰皾璇曠鐢ㄦ垨鍒犻櫎璇ユ洸
- **THEN** 瀹㈡埛绔?MUST NOT 瀹屾垚璇ョ鐢?鍒犻櫎
- **AND** MUST 鎻愮ず鑷冲皯淇濈暀涓€棣?
#### Scenario: 鍏佽澶氭洸鏃剁鐢?
- **WHEN** 鍚敤鏇叉暟澶т簬 1 涓旂敤鎴风鐢ㄥ叾涓竴棣栧唴缃洸
- **THEN** 瀹㈡埛绔?MUST 鍏佽绂佺敤骞舵洿鏂板彲鎾斁闆嗗悎

### Requirement: 鏈湴瀵煎叆 MUST 浠呮帴鍙?mp3

When the user chooses a local file to add as a custom track, the client MUST accept only mp3 files and MUST reject other extensions or containers with a clear error. Accepted files MUST be copied into app-local storage for playback.

鐢ㄦ埛閫夋嫨鏈湴鏂囦欢鍔犲叆鑷畾涔夋洸鏃讹紝瀹㈡埛绔?MUST 浠呮帴鍙?mp3锛孧UST 鎷掔粷鍏跺畠鏍煎紡骞剁粰鍑烘槑纭敊璇紱鎺ュ彈鐨勬枃浠?MUST 澶嶅埗鍒板簲鐢ㄦ湰鍦板瓨鍌ㄤ緵鎾斁銆?
#### Scenario: 瀵煎叆 mp3 鎴愬姛

- **WHEN** 鐢ㄦ埛閫夋嫨涓€涓湰鍦?`.mp3` 鏂囦欢
- **THEN** 瀹㈡埛绔?MUST 灏嗗叾澶嶅埗涓鸿嚜瀹氫箟鏇插苟鍔犲叆鏇插簱闃熷熬

#### Scenario: 鎷掔粷闈?mp3

- **WHEN** 鐢ㄦ埛閫夋嫨闈?mp3 鏂囦欢
- **THEN** 瀹㈡埛绔?MUST NOT 鍔犲叆鏇插簱
- **AND** MUST 鎻愮ず浠呮敮鎸?mp3

### Requirement: 褰曢煶鑷畾涔夋洸 MUST 浠ュ钩鍙板弸濂芥牸寮忚惤鐩樺苟鍙挱鏀?
The client MUST allow the user to record audio as a custom track, persist it in a platform-friendly container (not required to be mp3), and play it through the same local player path as imported tracks.

瀹㈡埛绔?MUST 鍏佽鐢ㄦ埛褰曢煶涓鸿嚜瀹氫箟鏇诧紝浠ュ钩鍙板弸濂藉鍣ㄨ惤鐩橈紙涓嶅繀涓?mp3锛夛紝骞?MUST 涓庡鍏ユ洸璧板悓涓€鏈湴鎾斁璺緞銆?
#### Scenario: 褰曢煶淇濆瓨

- **WHEN** 鐢ㄦ埛瀹屾垚涓€娈靛綍闊冲苟纭淇濆瓨
- **THEN** 瀹㈡埛绔?MUST 灏嗗綍闊冲啓鍏ユ湰鍦版枃浠跺苟浣滀负鑷畾涔夋洸鍔犲叆闃熷熬

#### Scenario: 褰曢煶鍙挱鏀?
- **WHEN** 鏇插簱涓瓨鍦ㄥ綍闊宠嚜瀹氫箟鏇蹭笖濞变箰椤佃Е鍙戞挱鏀捐鏇?- **THEN** 瀹㈡埛绔?MUST 鑳芥甯稿紑濮嬫挱鏀捐鏂囦欢

### Requirement: 鎾斁妯″紡 MUST 鏀寔椤哄簭寰幆涓庨殢鏈?
The client MUST persist a play mode of either sequential loop or shuffle. When advancing to the next track (finger release while stopped, or auto-next on complete), sequential mode MUST advance by library order with wrap-around; shuffle MUST pick another enabled track according to shuffle rules (MUST NOT stuck on a single track when more than one is enabled).

瀹㈡埛绔?MUST 鎸佷箙鍖栭『搴忓惊鐜垨闅忔満鎾斁妯″紡锛涘彇涓嬩竴棣栨椂锛岄『搴忔ā寮?MUST 鎸夋洸搴撻『搴忓惊鐜紱闅忔満妯″紡鍦ㄥ浜庝竴棣栧惎鐢ㄦ椂 MUST NOT 姘歌繙鍋滃湪鍚屼竴棣栥€?
#### Scenario: 椤哄簭寰幆鎹笅涓€棣?
- **WHEN** 鎾斁妯″紡涓洪『搴忓惊鐜笖褰撳墠鏇蹭箣鍚庡瓨鍦ㄥ惎鐢ㄦ洸鎴栭渶鍥炵粫
- **THEN** 涓嬩竴棣?MUST 涓烘洸搴撻『搴忎腑鐨勪笅涓€棣栧惎鐢ㄦ洸锛堟湯灏惧洖缁曞埌棣栵級

#### Scenario: 闅忔満鍙栦笅涓€棣?
- **WHEN** 鎾斁妯″紡涓洪殢鏈轰笖鍚敤鏇叉暟澶т簬 1
- **THEN** 涓嬩竴棣?MUST 浠庡惎鐢ㄦ洸涓€夊彇锛屼笖 MUST NOT 寮哄埗鎭掍负褰撳墠鏇?

### Requirement: 鎾畬鑷姩涓嬩竴棣栧紑鍏?MUST 鐢熸晥

When auto-play-next is enabled and a track completes naturally, the client MUST start the next track per the active play mode. When disabled, playback MUST stop at end of track and leave the session in a stopped state with a current track identity retained for subsequent next-track selection.

鑷姩涓嬩竴棣栧紑鍚笖鑷劧鎾畬鏃讹紝瀹㈡埛绔?MUST 鎸夊綋鍓嶆ā寮忓紑濮嬩笅涓€棣栵紱鍏抽棴鏃?MUST 鍋滃湪缁撴潫鎬佸苟淇濈暀褰撳墠鏇茶韩浠戒緵鍚庣画銆屼笅涓€棣栥€嶉€夊彇銆?
#### Scenario: 鑷姩涓嬩竴棣栧紑鍚?
- **WHEN** 鑷姩涓嬩竴棣栧紑鍚笖褰撳墠鏇茶嚜鐒舵挱鏀剧粨鏉?- **THEN** 瀹㈡埛绔?MUST 鑷姩寮€濮嬫寜妯″紡閫夊嚭鐨勪笅涓€棣?
#### Scenario: 鑷姩涓嬩竴棣栧叧闂?
- **WHEN** 鑷姩涓嬩竴棣栧叧闂笖褰撳墠鏇茶嚜鐒舵挱鏀剧粨鏉?- **THEN** 瀹㈡埛绔?MUST 鍋滄鎾斁涓?MUST NOT 鑷姩寮€鎾笅涓€棣?

### Requirement: 濞变箰鑳屾櫙鑹?MUST 鍙缃笖璺熸墜鐞?MUST 鐢ㄥ姣旇壊

The management screen MUST let the user set the entertainment background color and MUST persist it. On the entertainment screen, the follow-finger ball fill MUST be a light or dark contrasting color derived from that background (readable contrast), not a separately user-picked ball color.

绠＄悊椤?MUST 鍏佽璁剧疆骞舵寔涔呭寲濞变箰鑳屾櫙鑹诧紱濞变箰椤佃窡鎵嬬悆濉厖 MUST 鐢辫鑳屾櫙鑷姩鎺ㄥ娣?娴呭姣旇壊锛孧UST NOT 瑕佹眰鐢ㄦ埛鍗曠嫭閰嶇疆鐞冭壊銆?
#### Scenario: 璁剧疆鑳屾櫙鑹?
- **WHEN** 鐢ㄦ埛鍦ㄧ鐞嗛〉閫夋嫨涓€绉嶅ū涔愯儗鏅壊骞朵繚瀛?- **THEN** 杩涘叆濞变箰椤垫椂鍏ㄥ睆鑳屾櫙 MUST 涓鸿棰滆壊

#### Scenario: 璺熸墜鐞冨姣旇壊

- **WHEN** 鐢ㄦ埛鎵嬫寚鎸夊湪濞变箰椤典笂
- **THEN** 璺熸墜鐞?MUST 浠ョ浉瀵硅儗鏅彲杈ㄧ殑娣辫壊鎴栨祬鑹叉樉绀?

### Requirement: 濞变箰椤垫澗鎵?MUST 鍦ㄦ挱鏀句腑鍋滄銆佸湪鏈挱鏀炬椂寮€鎾笅涓€棣?
While a finger is down on the entertainment screen, the client MUST show a follow-finger ball under the pointer. On finger up: if audio is playing, the client MUST stop playback; if audio is not playing, the client MUST start the next track (strict next, never resume the stopped position as continue-play).

鎵嬫寚鎸変笅鏃?MUST 鏄剧ず璺熸墜鐞冿紱鎶捣鏃惰嫢姝ｅ湪鎾斁鍒?MUST 鍋滄锛涜嫢鏈湪鎾斁鍒?MUST 寮€鎾笅涓€棣栵紙涓ユ牸涓嬩竴棣栵紝MUST NOT 浠庡仠鎾綅缃画鎾級銆?
#### Scenario: 鎾斁涓澗鎵嬪仠姝?
- **WHEN** 濞变箰椤垫鍦ㄦ挱鏀句笖鐢ㄦ埛鏉炬墜
- **THEN** 瀹㈡埛绔?MUST 鍋滄鎾斁

#### Scenario: 鍋滄挱鍚庢澗鎵嬩笅涓€棣?
- **WHEN** 濞变箰椤靛浜庡仠鎾€侊紙宸叉湁褰撳墠鏇诧級涓旂敤鎴锋澗鎵?- **THEN** 瀹㈡埛绔?MUST 鎸夋挱鏀炬ā寮忓紑鎾笅涓€棣?- **AND** MUST NOT 浠庡仠鎾洸鐨勪腑鏂綅缃画鎾?

### Requirement: 杩涘叆濞变箰椤靛悗棣栨鏉炬墜 MUST 闅忔満寮€鎾?
After entering the entertainment screen, until a current track has been chosen, the first finger-up that starts playback MUST pick a random enabled track, regardless of the configured play mode. That track becomes the current track; subsequent next-track advances MUST follow the configured play mode (sequential continues from that track鈥檚 position).

杩涘叆濞变箰椤靛悗鍦ㄥ皻鏈€夊畾褰撳墠鏇蹭箣鍓嶏紝绗竴娆＄敤浜庡紑鎾殑鏉炬墜 MUST 闅忔満鎸戦€変竴棣栧惎鐢ㄦ洸锛堟棤瑙嗗綋鍓嶆挱鏀炬ā寮忥級锛涜鏇叉垚涓哄綋鍓嶆洸鍚庯紝鍚庣画涓嬩竴棣?MUST 閬靛惊宸查厤缃挱鏀炬ā寮忥紙椤哄簭妯″紡浠庡叾浣嶇疆缁х画锛夈€?
#### Scenario: 棣栨鏉炬墜闅忔満

- **WHEN** 鐢ㄦ埛鍒氳繘鍏ュū涔愰〉涓斿皻鏈湁褰撳墠鏇诧紝骞堕娆℃澗鎵嬭Е鍙戝紑鎾?- **THEN** 瀹㈡埛绔?MUST 浠庡惎鐢ㄦ洸涓殢鏈洪€夋嫨涓€棣栧苟寮€濮嬫挱鏀?
#### Scenario: 棣栨涔嬪悗椤哄簭缁х画

- **WHEN** 棣栨闅忔満寮€鎾悗鎾斁妯″紡涓洪『搴忓惊鐜紝鐢ㄦ埛鍋滄挱鍐嶆澗鎵?- **THEN** 涓嬩竴棣?MUST 涓烘洸搴撻『搴忎腑璇ラ殢鏈烘洸涔嬪悗鐨勪笅涓€棣栧惎鐢ㄦ洸锛堝惈鍥炵粫锛?

### Requirement: 濞变箰椤甸€€鍑?MUST 浠呴€氳繃鏃堕棿绐楀唴杩炵画涓ゆ绯荤粺杩斿洖

While the entertainment screen is active, the client MUST intercept system back (including Android back and iOS/system back gesture routed as pop) so the first back only shows a short hint and does not pop; a second back within a short documented time window (about 2 seconds) MUST pop the screen. The entertainment screen MUST NOT expose a conventional always-visible back button as the primary exit.

濞变箰椤垫縺娲绘椂锛屽鎴风 MUST 鎷︽埅绯荤粺杩斿洖锛氱涓€娆′粎鎻愮ず涓?MUST NOT 閫€鍑猴紱绾?2 绉掓椂闂寸獥鍐呯浜屾杩斿洖 MUST 閫€鍑恒€侻UST NOT 浠ュ父鏄捐繑鍥炴寜閽綔涓轰富閫€鍑烘柟寮忋€?
#### Scenario: 绗竴娆¤繑鍥炰笉閫€鍑?
- **WHEN** 鐢ㄦ埛鍦ㄥū涔愰〉绗竴娆¤Е鍙戠郴缁熻繑鍥?- **THEN** 瀹㈡埛绔?MUST 淇濈暀濞变箰椤?- **AND** MUST 鎻愮ず鍐嶆寜涓€娆￠€€鍑猴紙鎴栫瓑浠锋枃妗堬級

#### Scenario: 鏃堕棿绐楀唴绗簩娆¤繑鍥為€€鍑?
- **WHEN** 鐢ㄦ埛鍦ㄦ彁绀哄悗绾?2 绉掑唴鍐嶆瑙﹀彂绯荤粺杩斿洖
- **THEN** 瀹㈡埛绔?MUST 鍏抽棴濞变箰椤靛苟杩斿洖绠＄悊椤碉紙鎴栬繘鍏ュ墠涓€椤碉級

#### Scenario: 瓒呮椂鍚庨渶閲嶆柊鍙岀‘璁?
- **WHEN** 绗竴娆¤繑鍥炲悗瓒呰繃鏃堕棿绐楀啀瑙﹀彂杩斿洖
- **THEN** 瀹㈡埛绔?MUST 鍐嶆浠呮彁绀轰笖 MUST NOT 閫€鍑?

### Requirement: 濞变箰椤?MUST 淇濇寔甯镐寒骞跺湪灏藉姏閿侀〉涓嬩簬杩涘叆鍚庡彴鏃跺仠鎾?
While the entertainment screen is visible, the client MUST keep the screen awake. The client MUST best-effort discourage accidental exit (intercept back as specified) but MUST NOT claim or require blocking Home/recents/system multitasking. When the app goes to inactive/paused background, the client MUST stop entertainment playback.

濞变箰椤靛彲瑙佹湡闂村鎴风 MUST 淇濇寔灞忓箷甯镐寒锛汳UST 灏藉姏鍑忓皯璇€€鍑猴紙鍚繑鍥炴嫤鎴級锛屼絾 MUST NOT 鎵胯鎷︽埅 Home/澶氫换鍔★紱杩涘叆 inactive/paused 鍚庡彴鏃?MUST 鍋滄濞变箰鎾斁銆?
#### Scenario: 鍓嶅彴甯镐寒

- **WHEN** 濞变箰椤靛浜庡墠鍙板彲瑙?- **THEN** 瀹㈡埛绔?MUST 璇锋眰灞忓箷甯镐寒

#### Scenario: 绂诲紑濞变箰椤佃В闄ゅ父浜師鍥?
- **WHEN** 鐢ㄦ埛閫€鍑哄ū涔愰〉涓旀棤鍏跺畠鍔熻兘浠嶈姹傚父浜?- **THEN** 瀹㈡埛绔?MUST 閲婃斁鏈〉甯镐寒鍘熷洜

#### Scenario: 杩涘悗鍙板仠鎾?
- **WHEN** 濞变箰椤典細璇濅腑搴旂敤杩涘叆 paused/inactive
- **THEN** 瀹㈡埛绔?MUST 鍋滄褰撳墠濞变箰鎾斁

### Requirement: 骞煎効濞变箰 MUST 绾湰鍦颁笖涓嶄緷璧栧悗绔?
Entertainment library metadata, preferences, imported files, and recordings MUST be stored and resolved on-device. The client MUST NOT require network calls to open the management screen, play bundled/custom tracks, or persist entertainment settings.

鏇插簱鍏冩暟鎹€佸亸濂姐€佸鍏ヤ笌褰曢煶 MUST 鍦ㄨ澶囨湰鍦板瓨鍌ㄤ笌瑙ｆ瀽锛涙墦寮€绠＄悊椤点€佹挱鏀惧唴缃?鑷畾涔夋洸銆佹寔涔呭寲璁剧疆 MUST NOT 渚濊禆缃戠粶璇锋眰銆?
#### Scenario: 绂荤嚎鍙敤

- **WHEN** 璁惧鏃犵綉缁?- **THEN** 鐢ㄦ埛浠?MUST 鑳芥墦寮€绠＄悊椤点€佽繘鍏ュū涔愰〉骞舵挱鏀惧凡鏈夊惎鐢ㄦ洸

### Requirement: 娱乐页 MUST 展示曲名与播放状态且不含进度

While a track is associated with the entertainment session (playing, loading, or paused-ready), the client MUST show that track’s title and a status among at least: playing, loading, paused. The client MUST NOT show playback progress (bar or elapsed/remaining time). Title and status colors MUST remain readable against the entertainment background.

娱乐会话已关联曲目时（播放中 / 加载中 / 已暂停），客户端 MUST 展示该曲标题与状态（至少含播放中、加载中、已暂停）；MUST NOT 展示进度条或已播/剩余时长；文案颜色 MUST 相对娱乐背景可读。

#### Scenario: 播放中显示

- **WHEN** 娱乐页正在播放某一曲
- **THEN** 客户端 MUST 显示该曲标题与「播放中」（或等价文案）
- **AND** MUST NOT 显示进度条或时间进度

#### Scenario: 加载中显示

- **WHEN** 娱乐页正在为某一曲加载音源
- **THEN** 客户端 MUST 显示该曲标题与「加载中」（或等价文案）

#### Scenario: 暂停就绪显示

- **WHEN** 娱乐页已预加载下一首并处于暂停态
- **THEN** 客户端 MUST 显示该下一首标题与「已暂停」（或等价文案）

### Requirement: 娱乐页空闲无轨时 MUST 显示一行弱提示

When the entertainment screen has no current track yet, the client MUST show a single subdued hint line inviting the user to tap/release to start. The hint MUST NOT be a primary chrome control or back affordance.

尚无当前曲时，客户端 MUST 显示一行弱提示引导松手开始；MUST NOT 将该提示做成主返回或常显退出控件。

#### Scenario: 首屏弱提示

- **WHEN** 用户刚进入娱乐页且尚未选定当前曲
- **THEN** 客户端 MUST 显示一行弱提示（例如「点一下开始」或等价）

### Requirement: 手指按下时播放信息 MUST 淡出

While a finger is down on the entertainment screen, the title/status (or idle hint) overlay MUST fade out or become effectively non-visible; when the finger is up, the overlay MUST return to normal visibility when there is content to show.

手指按下期间，曲名/状态（或空闲弱提示）MUST 淡出或不可见；手指抬起后若有内容 MUST 恢复可见。

#### Scenario: 按下淡出

- **WHEN** 用户手指按在娱乐页上且信息区原本可见
- **THEN** 信息区 MUST 淡出或不可见

#### Scenario: 抬起恢复

- **WHEN** 用户松手且存在应展示的标题/状态或空闲提示
- **THEN** 信息区 MUST 恢复可见

### Requirement: 娱乐页松手 MUST 停播后预加载下一首并暂停就绪

While a finger is down, the client MUST show a follow-finger ball. On finger up: if audio is playing, the client MUST stop output, resolve the next enabled track per play mode, preload it, enter paused-ready on that next track, and show it as paused (MUST NOT remain on the just-stopped track). If already paused-ready, the client MUST start playing that prepared track (MUST NOT resume a mid-track position of a previously stopped song). First finger-up with no current track MUST pick a random enabled track, load it, and play it.

手指按下 MUST 显示跟手球。松手时：若正在播放则 MUST 停止，按模式解析下一首并预加载后进入该曲暂停就绪（MUST NOT 停在刚停播那首）；若已暂停就绪则 MUST 开播该曲。无当前曲的首次松手 MUST 随机选曲、加载并直接播放。

#### Scenario: 播放中松手进入下一首暂停

- **WHEN** 娱乐页正在播放曲 A 且用户松手
- **THEN** 客户端 MUST 停止 A 的播放
- **AND** MUST 按播放模式选定下一首 B、预加载 B，并进入 B 的暂停就绪态
- **AND** 展示 MUST 反映 B 与已暂停（加载过程中可为加载中）

#### Scenario: 暂停就绪后再松手开播

- **WHEN** 娱乐页已对曲 B 处于暂停就绪且用户松手
- **THEN** 客户端 MUST 开始播放 B
- **AND** MUST NOT 从已停播曲的中断位置续播

#### Scenario: 首次无轨松手随机开播

- **WHEN** 用户刚进入娱乐页且尚未有当前曲，并首次松手
- **THEN** 客户端 MUST 从启用曲中随机选择一首，加载后开始播放

### Requirement: 自然播完时自动下一首关 MUST 进入下一首暂停就绪

When auto-play-next is enabled and a track completes naturally, the client MUST load and start the next track per play mode. When disabled and a track completes naturally, the client MUST stop audible output and enter the same paused-ready next-track state as a finger-up stop.

自动下一首开启且自然播完时，客户端 MUST 按模式加载并开始下一首；关闭时 MUST 停止出声并进入与松手停播相同的「下一首暂停就绪」态。

#### Scenario: 自动下一首开启

- **WHEN** 自动下一首开启且当前曲自然播放结束
- **THEN** 客户端 MUST 自动开始按模式选出的下一首（可经加载中）

#### Scenario: 自动下一首关闭

- **WHEN** 自动下一首关闭且当前曲自然播放结束
- **THEN** 客户端 MUST 停止出声
- **AND** MUST 预加载按模式选出的下一首并进入暂停就绪
- **AND** MUST NOT 自动开播该下一首

### Requirement: 娱乐页双返回第二次 MUST 实际关闭路由

While the entertainment screen is active, the client MUST intercept system back so the first back only shows a short hint and does not leave; a second back within about 2 seconds MUST actually dismiss the entertainment route even when route `canPop` is false (MUST NOT no-op via `maybePop`). The screen MUST NOT expose a conventional always-visible back button as the primary exit.

娱乐页 MUST 拦截系统返回：第一次仅提示；约 2 秒内第二次 MUST **实际关闭**娱乐路由（`canPop: false` 时亦须成功 pop）。MUST NOT 以常显返回按钮作为主退出方式。

#### Scenario: 第一次返回不退出

- **WHEN** 用户在娱乐页第一次触发系统返回
- **THEN** 客户端 MUST 保留娱乐页
- **AND** MUST 提示再按一次退出（或等价文案）

#### Scenario: 时间窗内第二次返回退出

- **WHEN** 用户在提示后约 2 秒内再次触发系统返回
- **THEN** 客户端 MUST 关闭娱乐页并返回管理页（或进入前一页）
- **AND** 用户 MUST 能观察到已离开娱乐全屏

#### Scenario: 超时后需重新双确认

- **WHEN** 第一次返回后超过时间窗再触发返回
- **THEN** 客户端 MUST 再次仅提示且 MUST NOT 退出

### Requirement: 自定义曲 MUST 支持重命名展示标题

The client MUST allow the user to rename any custom track (imported or recorded). Renaming MUST update only the display title in local metadata and MUST NOT rename or move the underlying file. Empty titles MUST be rejected.

客户端 MUST 允许重命名任意自定义曲（导入或录音）；MUST 仅更新本地展示标题，MUST NOT 改动底层文件名/路径；空标题 MUST 拒绝。

#### Scenario: 重命名成功

- **WHEN** 用户为某一自定义曲提交非空新标题
- **THEN** 曲库列表 MUST 显示新标题
- **AND** 娱乐页展示该曲时 MUST 使用新标题

#### Scenario: 空标题拒绝

- **WHEN** 用户提交空白标题
- **THEN** 客户端 MUST NOT 保存该标题
- **AND** MUST 提示标题不能为空（或等价）

### Requirement: 曲库 MUST 支持试听内置与自定义曲

On the management library list, the client MUST provide preview playback for both bundled and custom tracks. Tapping preview on a track that is already previewing MUST stop preview. Starting entertainment play or starting a new recording MUST stop any active preview.

管理页曲库 MUST 支持试听内置与自定义曲；对正在试听的同一首再点 MUST 停止；进入娱乐或开始新录音 MUST 停止试听。

#### Scenario: 试听内置

- **WHEN** 用户在曲库对一首启用内置曲发起试听
- **THEN** 客户端 MUST 开始播放该内置曲

#### Scenario: 试听自定义

- **WHEN** 用户对一首自定义曲发起试听
- **THEN** 客户端 MUST 开始播放该自定义文件

#### Scenario: 再点停止

- **WHEN** 某曲正在试听且用户再次对其触发试听控件
- **THEN** 客户端 MUST 停止试听

#### Scenario: 进娱乐停试听

- **WHEN** 试听进行中且用户进入娱乐界面
- **THEN** 客户端 MUST 停止试听播放

### Requirement: 录音采集 MUST 启用 AGC 且播录音 MUST 固定抬音量

When recording a custom track, the client MUST use a record configuration with automatic gain control enabled. When playing or previewing a track whose source is recorded, the client MUST apply a fixed playback volume gain greater than 1.0. Imported custom tracks and bundled tracks MUST play at normal volume (gain 1.0). The client MUST NOT expose a user-facing gain slider for this behavior.

录音 MUST 启用 AGC；播放或试听「录音」来源曲 MUST 使用固定 >1 的播时增益；导入曲与内置曲 MUST 以增益 1.0 播放；MUST NOT 提供增益滑条。

#### Scenario: 录音使用 AGC

- **WHEN** 用户在娱乐中心开始录音
- **THEN** 采集配置 MUST 启用 automatic gain control

#### Scenario: 播录音抬音

- **WHEN** 娱乐页或试听播放一首 source=录音 的曲
- **THEN** 播放器音量增益 MUST 高于内置曲默认增益

#### Scenario: 导入与内置不抬音

- **WHEN** 播放一首导入 mp3 或内置曲
- **THEN** 播放器音量增益 MUST 与内置默认一致（不额外抬音）

### Requirement: 娱乐页曲名与状态 MUST 全屏居中

On the entertainment screen, the idle hint or current title-and-status overlay MUST be centered both horizontally and vertically in the full-screen play area (respecting safe insets as needed for readability). Finger-down fade-out behavior MUST remain. The overlay MUST remain non-interactive (`IgnorePointer` or equivalent) so it does not block follow-finger gestures.

娱乐页空闲弱提示或曲名+状态 MUST 在全屏播放区内水平与垂直居中；手指按下淡出 MUST 保留；信息层 MUST 不拦截跟手手势。

#### Scenario: 播放信息居中

- **WHEN** 娱乐页正在展示某一曲的标题与状态
- **THEN** 该信息 MUST 出现在屏幕中央区域（非仅顶部贴边）

#### Scenario: 空闲提示居中

- **WHEN** 娱乐页尚无当前曲
- **THEN** 弱提示 MUST 全屏居中显示

### Requirement: 管理漏斗交互 MUST 上报 client-usage 且娱乐页触控 MUST NOT 上报

From EdgeDock interactive open through manage-screen controls and enter-play, the client MUST fire-and-forget client-usage reports per `observability` baby-play featureIds. Entertainment fullscreen press/release, follow-finger ball, and double-back exit MUST NOT emit baby-play usage events. Reports MUST NOT block UI and MUST follow silent-failure and auth rules.

自 EdgeDock 点按打开管理页起，管理页全量可操作控件与「进入娱乐」MUST 按 observability 登记的 featureId 异步上报；娱乐全屏触控与双返回 MUST NOT 报 baby-play usage；上报 MUST NOT 阻断 UI。

#### Scenario: 点入口球上报

- **WHEN** 用户对幼儿娱乐 EdgeDock 完成 interactive 点按并打开管理页
- **THEN** 客户端 MUST 异步上报入口点击类 baby-play usage 事件

#### Scenario: 管理页展示上报

- **WHEN** 幼儿娱乐管理页变为可见
- **THEN** 客户端 MUST 上报管理页展示事件

#### Scenario: 管理控件操作上报

- **WHEN** 用户在管理页完成播放模式切换、自动下一首切换、打开取色、导入成功、录音开始或保存成功、内置启停、试听开始、重命名成功、删除成功或点击进入娱乐
- **THEN** 客户端 MUST 对应该操作上报一条稳定 featureId 的 usage 事件

#### Scenario: 娱乐页触控不报

- **WHEN** 用户在娱乐全屏页按住、松手、移动跟手球或触发双返回
- **THEN** 客户端 MUST NOT 因此上报 baby-play client-usage 事件

### Requirement: 娱乐页 MUST 提供可记忆的空闲取消常亮策略

The client MUST persist an entertainment idle policy: a finite idle duration (default 3 minutes) that releases baby-play wake-lock, or an always-on option. Pointer interaction MUST reset the idle timer and re-enable wake-lock if it was released. Leaving the play screen MUST release baby-play wake-lock.

娱乐页 MUST 可记忆空闲策略（默认 3 分钟取消常亮，或一直常亮）；触控 MUST 重置计时并恢复常亮；离开 MUST 取消娱乐常亮。

#### Scenario: 默认三分钟取消常亮

- **WHEN** 策略为默认有限时长且用户进入娱乐页后连续无触控达到该时长
- **THEN** 客户端 MUST 取消幼儿娱乐强制常亮

#### Scenario: 一直常亮

- **WHEN** 用户选择一直常亮并停留在娱乐页
- **THEN** 客户端 MUST NOT 因空闲计时取消娱乐常亮

#### Scenario: 再触控恢复常亮

- **WHEN** 因空闲已取消常亮且用户再次触控娱乐页
- **THEN** 客户端 MUST 重新启用娱乐常亮并重置空闲计时

### Requirement: 空闲取消常亮 MUST NOT 因此停播音频

When baby-play wake-lock is released due to idle timeout, the client MUST NOT stop or pause entertainment audio solely because of that release.

因空闲取消常亮 MUST NOT 单独导致停播或暂停。

#### Scenario: 超时后仍可出声

- **WHEN** 空闲超时已取消常亮且当前曲仍在播放中
- **THEN** 客户端 MUST NOT 仅因该超时而停止播放

### Requirement: 导入 MUST 接受双端常见音频扩展名

The import picker MUST accept a documented whitelist (at least mp3, m4a, aac, wav, plus common types such as ogg/3gp/caf as applicable). Files MUST keep their original extension. Unsupported types MUST be rejected clearly.

导入 MUST 支持白名单格式并保留扩展名；非白名单 MUST 拒绝并提示。

#### Scenario: 导入 m4a 成功

- **WHEN** 用户选择白名单内的 m4a 并导入成功
- **THEN** 曲库 MUST 出现该自定义曲且可试听/娱乐播放

#### Scenario: 非白名单拒绝

- **WHEN** 用户选择不在白名单内的文件
- **THEN** 客户端 MUST NOT 写入曲库并 MUST 提示格式不支持

### Requirement: 自定义曲 MUST 可独立配置系统音量抬升量

Each custom track MUST persist its own relative system-volume boost Δ. New recordings MUST default to 0.2; new imports MUST default to 0.0. Management UI MUST edit Δ for custom tracks only. Bundled tracks MUST NOT show a boost control and MUST use Δ 0.

自定义曲 MUST 各自持久化 Δ（录音默认 0.2、导入默认 0）；内置 MUST NOT 展示抬升控件且 Δ=0。

#### Scenario: 新录音默认抬升

- **WHEN** 用户保存一段新录音到曲库
- **THEN** 该曲 system volume boost MUST 默认为 20%（或等价 0.2）

#### Scenario: 内置无抬升控件

- **WHEN** 用户查看管理页内置曲行
- **THEN** 界面 MUST NOT 展示系统音量抬升调节控件

### Requirement: 播/试听 MUST 按当前曲 Δ 应用系统音量会话

Starting playback or preview MUST apply the current track’s Δ via the shared system-volume session, restoring any prior boost before applying a new one when switching. User volume-key changes during a boost window MUST skip auto-restore.

播/试听 MUST 按当前曲 Δ 应用会话（切曲先还原再抬）；用户改键 MUST NOT 自动还原。

#### Scenario: 切曲按新 Δ

- **WHEN** 从一首已抬升的录音切到 Δ=0 的导入曲且用户未改音量键
- **THEN** 客户端 MUST 还原抬升前系统音量且 MUST NOT 再抬升

### Requirement: 管理页试听 MUST 按当前曲 Δ 应用系统音量会话

Tapping the manage-screen preview control MUST apply the current track’s system-volume boost Δ via the shared session before audible preview starts. Builtin tracks MUST use Δ 0. Stopping preview MUST restore prior volume unless the user changed volume keys during the boost window.

管理页试听按钮 MUST 按当前曲 Δ 经共用会话抬升后再出声；内置 Δ=0；停止试听 MUST 按既有规则还原（用户改键则跳过还原）。

#### Scenario: 自定义录音试听抬升

- **WHEN** 用户对 Δ=0.2 的录音曲点试听且媒体音量未满
- **THEN** 客户端 MUST 在出声前将系统媒体音量相对抬升约 0.2（钳制到 1.0），且 MUST 与娱乐播放共用同一会话实现

#### Scenario: 停止试听还原

- **WHEN** 用户停止试听且抬升窗口内未改音量键
- **THEN** 客户端 MUST 将系统音量还原到抬升前的值

### Requirement: 进入娱乐 MUST 停止管理页试听

Navigating from the manage screen into the entertainment play screen MUST stop any active library preview and restore the system-volume session as for a normal preview stop, so play and preview NEVER share concurrent players on the same session.

从管理页进入娱乐界面 MUST 停止进行中的曲库试听并按停止试听规则处理会话，禁止试听与娱乐并发争用。

#### Scenario: 试听中进入娱乐

- **WHEN** 管理页正在试听某曲且用户点「进入娱乐界面」
- **THEN** 客户端 MUST 停止试听播放器，且 MUST NOT 让试听与娱乐页播放器同时持有活跃抬升会话而不清理

### Requirement: 娱乐页 MUST 展示绝对系统音量与当前曲 Δ

While the entertainment play screen is visible, the client MUST show the current system media volume as a percentage and the boost Δ of the current track (or Δ 0 when idle / builtin / no boost). The display MUST update when volume keys or the session change the system volume. Finger-down dimming MUST follow the same fade behavior as the title/status layer.

娱乐页可见时 MUST 展示当前系统媒体音量百分比与当前曲 Δ（无曲或 Δ=0 时如实显示）；音量键或会话变更 MUST 刷新；手指按下 MUST 与曲名层一并淡出。

#### Scenario: 播放中展示绝对 + Δ

- **WHEN** 娱乐页正在播放 Δ=0.2 的自定义曲且系统音量为约 0.62
- **THEN** 界面 MUST 同时展示绝对音量约 62% 与 +20%（或等价文案），且两者 MUST 可读

#### Scenario: 音量键刷新

- **WHEN** 娱乐页可见且用户按下系统音量键改变媒体音量
- **THEN** 界面上的绝对音量百分比 MUST 更新为新值

#### Scenario: idle 仍显示绝对音量

- **WHEN** 娱乐页处于 idle（尚未选曲播放）
- **THEN** 界面 MUST 仍展示当前系统绝对音量；Δ MUST 显示为 +0% 或不显示抬升量（二者择一，但 MUST NOT 伪造非零 Δ）

### Requirement: 自定义曲 MUST 可启用或禁用且默认启用

Each custom track MUST persist an enabled flag defaulting to true. Disabling MUST keep the track in the manage list with its file and metadata. Enabling MUST return it to the entertainment playable set. The manage UI MUST expose an enable control in addition to delete.

自定义曲 MUST 持久化启用标志（默认 true）；禁用 MUST 保留列表项与文件；管理 UI MUST 提供启用控件且 MUST NOT 以禁用替代删除入口。

#### Scenario: 禁用后仍在列表

- **WHEN** 用户关闭某自定义曲的启用开关且未导致空库
- **THEN** 该曲 MUST 仍出现在管理页曲库列表，且其音频文件 MUST NOT 被删除

#### Scenario: 新曲默认启用

- **WHEN** 用户新导入或新保存录音到曲库
- **THEN** 该自定义曲 enabled MUST 默认为 true

### Requirement: 娱乐可播列表 MUST 排除已禁用自定义曲

The entertainment enabled-track list MUST include only non-disabled builtins and custom tracks whose enabled flag is true. Disabled custom tracks MUST NOT be selected by resolve-next, first-random start, or auto-next.

娱乐启用列表 MUST 仅含未禁用内置与 `enabled==true` 的自定义曲；禁用自定义曲 MUST NOT 被下一首/首次随机/自动下一首选中。

#### Scenario: 禁用曲不进轮播

- **WHEN** 某自定义曲已禁用且仍有其他启用曲
- **THEN** 进入娱乐并推进曲目时 MUST NOT 播到该禁用曲

### Requirement: 禁用自定义曲 MUST NOT 导致空库

Turning off a custom track’s enabled flag MUST be rejected with a user-visible error when that action would leave zero playable tracks. Re-enabling a disabled custom track MUST always be allowed.

当关闭启用会使可播曲数为 0 时 MUST 拒绝并提示；重新启用不被该门闸阻挡。

#### Scenario: 最后一首不可关

- **WHEN** 当前仅剩一首启用曲且其为某自定义曲，用户试图关闭其启用
- **THEN** 客户端 MUST NOT 将该曲设为禁用，并 MUST 提示用户

### Requirement: 禁用自定义曲仍可试听与编辑

While a custom track is disabled, the manage screen MUST still allow preview, rename, system-volume boost edit, and delete.

禁用状态下 MUST 仍允许试听、重命名、调节系统音量抬升与删除。

#### Scenario: 禁用后试听

- **WHEN** 用户对已禁用自定义曲点试听
- **THEN** 客户端 MUST 仍可预览该曲音频（按既有试听与音量会话规则）

### Requirement: 自定义曲管理行 MUST 右侧常显启用开关且编辑删除经左滑

Each custom track manage row MUST show an always-visible enable switch in the trailing position like bundled tracks. Rename and delete MUST be revealed by left-swipe actions only, not by occupying that trailing switch. A boost slider MAY stay on a secondary row.

自定义曲管理行 MUST 右侧常显启用开关（同内置）；重命名/删除 MUST 仅经左滑展开；抬升滑条可留次行。

#### Scenario: 静止态可见开关

- **WHEN** 用户打开管理页并查看任一自定义曲行（未左滑）
- **THEN** 该行右侧 MUST 可见启用开关，且 MUST NOT 要求左滑后才能看到该开关

#### Scenario: 左滑露出编辑与删除

- **WHEN** 用户对自定义曲行向左滑动以展开操作
- **THEN** 界面 MUST 露出重命名与删除操作入口

#### Scenario: 与内置扫视一致

- **WHEN** 用户对比内置曲行与自定义曲行的静止态
- **THEN** 两者 MUST 均在主行右侧呈现启用类开关（自定义为曲启用，内置为内置启用）
