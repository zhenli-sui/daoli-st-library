import io

p = r'C:\Library\DL_Process\FB_DL_PotlineAnodeChangeSeq.st'
s = io.open(p, encoding='utf-8').read()
log = []

# 1) 声明两个新定时器（紧跟 tonVerifyTo 声明之后）
anchor = '    tonVerifyTo : TON;                      // 确认相总超时 60 s，无条件刷新 / Verify timeout\n'
add = ('    tonNewAnode : TON;                      // 新极就位超时 90 s（R92 新增，防无限等待）/ New anode timeout\n'
       '    tonCover    : TON;                      // 覆盖相超时 120 s（R92 新增，防铺料执行器长通）/ Cover timeout\n')
if anchor in s and 'tonNewAnode' not in s:
    s = s.replace(anchor, anchor + add)
    log.append('decl OK')

# 2) 段 0 无条件刷新
anc2 = 'tonVerifyTo(IN := (_ePhase = E_DL_AnodeChangePhase.VERIFY), PT := T#60S);   // 确认相总超时 / Verify timeout\n'
add2 = ('tonNewAnode(IN := (_ePhase = E_DL_AnodeChangePhase.NEWANODE), PT := T#90S);  // 新极就位超时 / New anode\n'
        'tonCover(IN := (_ePhase = E_DL_AnodeChangePhase.COVER), PT := T#120S);     // 覆盖相超时 / Cover\n')
if anc2 in s:
    s = s.replace(anc2, anc2 + add2)
    log.append('refresh OK')

# 3) NEWANODE 相补超时分支
old_n = ('    ELSIF xNewAnodeReady THEN\n'
         '        _ePhase := E_DL_AnodeChangePhase.CLAMP;     // 新极就位：进紧卡具相 / Ready, clamp\n'
         '    END_IF\n')
new_n = ('    ELSIF xNewAnodeReady THEN\n'
         '        _ePhase := E_DL_AnodeChangePhase.CLAMP;     // 新极就位：进紧卡具相 / Ready, clamp\n'
         '    ELSIF tonNewAnode.Q THEN\n'
         '        _uFault := 16#0002_9324;                    // 故障级：新极就位超时（R92 补）/ New anode timeout\n'
         '        _bFault := TRUE;                            // 置故障锁存 / Set latch\n'
         '        _ePhase := E_DL_AnodeChangePhase.FAULT;     // 进故障相 / Enter fault\n'
         '    END_IF\n')
if old_n in s:
    s = s.replace(old_n, new_n)
    log.append('NEWANODE timeout OK')

# 4) COVER 相补超时分支（放在 ELSE 铺料指令之前）
old_c = ('    ELSE\n'
         '        _xCover := TRUE;                            // 覆盖指令（仅本相）/ Cover command')
new_c = ('    ELSIF tonCover.Q THEN\n'
         '        _uFault := 16#0002_9326;                    // 故障级：覆盖相超时，铺料长通（R92 补）/ Cover timeout\n'
         '        _bFault := TRUE;                            // 置故障锁存 / Set latch\n'
         '        _ePhase := E_DL_AnodeChangePhase.FAULT;     // 进故障相 / Enter fault\n'
         '    ELSE\n'
         '        _xCover := TRUE;                            // 覆盖指令（仅本相）/ Cover command')
if old_c in s:
    s = s.replace(old_c, new_c, 1)
    log.append('COVER timeout OK')

io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('\n'.join(log))
