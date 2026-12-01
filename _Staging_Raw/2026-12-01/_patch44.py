import io

p = r'C:\Library\DL_Base\FB_DL_SaltCrystMotherLiquorGuard.st'
s = io.open(p, encoding='utf-8').read()

# 1) 头注闭合符修正
s = s.replace(" *============================================================================*/\nFUNCTION_BLOCK",
              " *============================================================================*)\nFUNCTION_BLOCK")

# 2) 头注红线自检措辞改为单计时器
s = s.replace("R6 秒脉冲计时器与排放时长计时器均在 CASE 外无条件周期刷新，\n *                         IN 一律写成「(本相激活) AND (NOT 本实例.Q)」并与使能/闸门做与运算，\n *                         绝不把 TON 实例直接写进 IF 条件；",
              "R6 秒脉冲计时器在 CASE 外无条件周期刷新，IN 写成\n *                         「使能 AND 闸门 AND (NOT 本实例.Q)」并与许可做与运算，\n *                         绝不把 TON 实例直接写进 IF 条件；排放时长由同一秒脉冲递减计数；")

# 3) 删除未使用的 tonPurge
s = s.replace("    tonSec       : TON;           // 1 s 秒脉冲计时器 / One-second pulse timer\n    tonPurge     : TON;           // 排放时长计时器 / Purge duration timer\n",
              "    tonSec       : TON;           // 1 s 秒脉冲计时器 / One-second pulse timer\n")

# 4) 段 6 刷新：去掉 tonPurge
s = s.replace("tonSec  (IN := bEnable AND _bFin AND _bDom AND (NOT tonSec.Q),   PT := T#1S);\ntonPurge(IN := bEnable AND _bFin AND _bDom AND _bPurgeOn AND (NOT tonPurge.Q), PT := T#1S);",
              "tonSec  (IN := bEnable AND _bFin AND _bDom AND (NOT tonSec.Q),   PT := T#1S);")

# 5) 段 7 重写：窗口只在关闭态装载，秒脉冲递减
old7 = """(*--- 段 7｜跨拍计时与排放窗口推进（R20：撤销语义成立即清零） ----------------*)
IF tonSec.Q THEN
    IF _nSecCnt < DL_MLG_SEC_MAX THEN
        _nSecCnt := _nSecCnt + 1;                       // 秒计数累加 / Second counter grows
    END_IF
END_IF
(* 富集超限锁存：一旦超限即锁存，直到本轮排放走完才解除 *)
IF _bSo4Over OR _bCaMgOver THEN
    _bRichLatch := TRUE;
END_IF
(* 开阀条件：富集锁存 或 定时到点；两者任一成立即从秒计数重新起算 *)
IF _bRichLatch OR _bInterval THEN
    _nPurgeLeft := DL_MLG_PURGE_S;                      // 装载固定排放时长 / Load the fixed purge duration
    _nSecCnt    := 0;                                   // 定时判据起算归零 / Restart the interval counting
END_IF
_bPurgeOn := (_nPurgeLeft > 0);                         // 排放窗口判据
IF _bPurgeOn THEN
    _nPurgeLeft := _nPurgeLeft - 1;                     // 每秒递减 / Decrement every second
ELSE
    _nPurgeLeft := 0;                                   // 窗口外保持零（撤销语义） / Held at zero outside the window
END_IF
(* 排放走完即解除富集锁存，但若本拍仍在超限则下一拍立刻重新锁存 *)
IF _bRichLatch AND (NOT _bPurgeOn) AND (NOT _bSo4Over) AND (NOT _bCaMgOver) THEN
    _bRichLatch := FALSE;
END_IF"""

new7 = """(*--- 段 7｜跨拍计时与排放窗口推进（R20：撤销语义成立即清零） ----------------*)
IF tonSec.Q THEN
    IF _nSecCnt < DL_MLG_SEC_MAX THEN
        _nSecCnt := _nSecCnt + 1;                       // 秒计数累加 / Second counter grows
    END_IF
END_IF
(* 富集超限锁存：一旦超限即锁存，直到本轮排放走完且浓度回到限值以下才解除 *)
IF _bSo4Over OR _bCaMgOver THEN
    _bRichLatch := TRUE;
END_IF
(* 排放窗口：仅在窗口关闭态装载固定时长，避免逐拍重复装载导致永不结束 *)
_bPurgeOn := (_nPurgeLeft > 0);
IF (NOT _bPurgeOn) AND (_bRichLatch OR _bInterval) THEN
    _nPurgeLeft := DL_MLG_PURGE_S;                      // 装载固定排放时长 / Load the fixed purge duration
    _nSecCnt    := 0;                                   // 定时判据起算归零 / Restart the interval counting
    _bPurgeOn   := TRUE;                                // 窗口即刻开启 / Window opens immediately
END_IF
IF tonSec.Q AND _bPurgeOn THEN
    IF _nPurgeLeft > 0 THEN
        _nPurgeLeft := _nPurgeLeft - 1;                 // 每秒递减 / Decrement every second
    END_IF
END_IF
_bPurgeOn := (_nPurgeLeft > 0);                         // 递减后重新评估窗口判据 / Re-evaluate after decrement
(* 排放走完且浓度回到限值以下，富集锁存方可解除；仍超限则下一拍重新装载 *)
IF _bRichLatch AND (NOT _bPurgeOn) AND (NOT _bSo4Over) AND (NOT _bCaMgOver) THEN
    _bRichLatch := FALSE;
END_IF"""

if old7 not in s:
    print("MISS old7")
s = s.replace(old7, new7)

io.open(p, 'w', encoding='utf-8').write(s)
print("done")
