(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusSlaveIdCollisionDetect
 * 类型 (Type)           : FC（带静态指纹表）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·链路诊断
 * 功能 (Function)       :
 *   检测同一串行链路上"两个从站用同一个站号"（地址冲突）。
 *   这种故障的现场表征极具欺骗性：通信成功率约 50%，读回的值在两个设备之间跳变，
 *   偶发 0x02/0x03 异常，任何单点诊断都看不出错。判据是响应指纹——
 *   同一站号、同一功能码的响应，若字节数或首数据字节在两个取值间反复切换，
 *   就几乎只能是两台设备；单台设备不会在固定请求下返回两种长度。
 *   为什么不用"超时率"判：地址冲突时每个请求都有人应答，超时率反而很低，
 *   用它判会漏掉。指纹法对"同型号同固件的两台设备"仍可能失效（指纹相同），
 *   因此本件只报"疑似"，并把观测到的指纹种数一并输出，供人工用设备铭牌确认。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 串行链路规范
 *                         V1.02 第 2.3 节（从站地址唯一性）与现场排障实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 有静态状态，单链路单实例；bReset 清空指纹表
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nSlaveId : INT ｜ 本次响应对应的站号 1..247（0 为广播，不参与）
// [IN ] nFunc    : INT ｜ 响应功能码（异常响应传 0x80 位已剥离后的码）
// [IN ] nBytes   : INT ｜ 响应字节数（用于指纹）
// [IN ] nFirst   : INT ｜ 首数据字节值 0..255（异常响应传异常码）
// [IN ] bSample  : BOOL｜ 本周期是否有有效响应
// [IN ] bReset   : BOOL｜ 清空
// [OUT] nCollisionCnt : INT ｜ 累计指纹切换次数
// [OUT] nSuspectId    : INT ｜ 最近发生切换的站号（无则 0）
// [OUT] bCollision    : BOOL｜ nCollisionCnt > 0
// [OUT] nDistinct     : INT ｜ 当前站号已观测到的指纹种数（上限 4）
// 计算口径 / formula: 指纹 fp = nFunc*10000 + nBytes*100 + (nFirst MOD 100)
// 调用示例 / usage:
//   bOk := FC_DL_ModbusSlaveIdCollisionDetect(nSlaveId := 17, nFunc := 3, nBytes := 9,
//            nFirst := 0, bSample := bRsp, bReset := FALSE,
//            nCollisionCnt => nCc, nSuspectId => nSi, bCollision => bCo,
//            nDistinct => nD);
//   IF bCo THEN 置"站号冲突·需停机核对"报警; END_IF
// 扫描周期 / scan:  每次收到响应后调用；静态表 248 项
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusSlaveIdCollisionDetect : BOOL
VAR_INPUT
    nSlaveId : INT;
    nFunc    : INT;
    nBytes   : INT;
    nFirst   : INT;
    bSample  : BOOL;
    bReset   : BOOL;
END_VAR
VAR_OUTPUT
    nCollisionCnt : INT;
    nSuspectId    : INT;
    bCollision    : BOOL;
    nDistinct     : INT;
END_VAR
VAR
    aFp     : ARRAY[0..247] OF INT;   // 每站号的主指纹，0 表示未见
    aAlt    : ARRAY[0..247] OF INT;   // 备指纹（第二指纹）
    aHit    : ARRAY[0..247] OF INT;   // 该站号已见指纹种数
    bInit   : BOOL;
    i       : INT;
    nFp     : INT;
    nId     : INT;
    nMain   : INT;
    nAlt    : INT;
    nHitCnt : INT;
END_VAR

// 段 1｜一次性初始化（静态区首次扫描为 0，需显式清成"未见"语义）
IF NOT bInit THEN
    FOR i := 0 TO 247 DO
        aFp[i]  := 0;
        aAlt[i] := 0;
        aHit[i] := 0;
    END_FOR;
    nCollisionCnt := 0;
    nSuspectId    := 0;
    bInit := TRUE;
END_IF;

IF bReset THEN
    FOR i := 0 TO 247 DO
        aFp[i]  := 0;
        aAlt[i] := 0;
        aHit[i] := 0;
    END_FOR;
    nCollisionCnt := 0;
    nSuspectId    := 0;
END_IF;

// 段 2｜站号合法域：0=广播不应答，248..255 保留，均不入表
nId := nSlaveId;
IF (nId < 1) OR (nId > 247) THEN
    nDistinct := 0;
    bCollision := (nCollisionCnt > 0);
    FC_DL_ModbusSlaveIdCollisionDetect := FALSE;
    RETURN;
END_IF;

nDistinct := aHit[nId];
IF bSample THEN
    // 指纹必须避免负数：先钳到非负域再取模（负值取模在 IEC 里向零截断，
    // 会给出负指纹，让"同站号同请求"被误判成冲突；AUTHOR-R144 自审修正）
    IF nFunc < 0 THEN nFunc := 0; END_IF;
    IF nBytes < 0 THEN nBytes := 0; END_IF;
    IF nFirst < 0 THEN nFirst := 0; END_IF;
    nFp := (nFunc MOD 128) * 10000 + (nBytes MOD 100) * 100 + (nFirst MOD 100);
    IF aHit[nId] = 0 THEN
        aFp[nId]  := nFp;
        aAlt[nId] := 0;
        aHit[nId] := 1;
    ELSIF aFp[nId] = nFp THEN
        ;                                  // 指纹一致，正常
    ELSIF (aHit[nId] = 1) THEN
        aAlt[nId] := nFp;
        aHit[nId] := 2;
        nCollisionCnt := nCollisionCnt + 1;
        nSuspectId := nId;
    ELSIF aAlt[nId] = nFp THEN
        nCollisionCnt := nCollisionCnt + 1;   // 在两指纹间反复切换 = 持续冲突
        nSuspectId := nId;
    ELSE
        IF aHit[nId] < 4 THEN
            aHit[nId] := aHit[nId] + 1;       // 第三、第四种指纹，只记种数不再细分
        END_IF;
        nCollisionCnt := nCollisionCnt + 1;
        nSuspectId := nId;
    END_IF;
    nMain := aFp[nId];
    nAlt  := aAlt[nId];
    nHitCnt := aHit[nId];
    nDistinct := nHitCnt;
    IF (nMain <> 0) AND (nAlt <> 0) THEN
        bCollision := TRUE;
    END_IF;
ELSE
    bCollision := (nCollisionCnt > 0);
END_IF;

FC_DL_ModbusSlaveIdCollisionDetect := TRUE;
END_FUNCTION
