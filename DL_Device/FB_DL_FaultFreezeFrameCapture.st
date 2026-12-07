(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FaultFreezeFrameCapture
 * 类型 (Type)           : FB（边沿触发 + 环形快照，跨周期保持）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（故障证据）
 * 功能 (Function)       :
 *   故障冻结帧捕获：故障位上升沿的那一刻，把 8 路过程量整帧锁进环形缓冲（保留最近 3 帧）。
 *   为什么必须冻结：故障发生后再去读 PLC 的实时值，读到的是「故障之后」——泵已经停了、
 *   阀已经关了、温度已经开始回落，现场永远在争论「当时到底是多少」。
 *   冻结帧就是把那一刻的证据固定下来，和汽车 ECU 的 freeze frame 一个道理。
 *   3 帧而非 1 帧：间歇故障常连着来两三次，留着前一帧才能看到「第一次和第二次有何不同」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务 0x19 读取 DTC
 *                         快照 freeze frame 的数据组织）、ISO 15031-5 / SAE J1979（OBD-II
 *                         冻结帧语义）、IEC 62682 报警系统生命周期（事件证据留存）；
 *                         实现自写，未复制任何源码行
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用数组与位运算，
 *                         时间戳用调用方给的 DWORD 毫秒，不依赖 RTC 库
 * 接口约定 (Contract)   : 仅在 bFault 上升沿捕获（同周期可连续捕获多次则只取第一次）；
 *                         时间戳单位 ms，由调用方提供单调计数器（溢出回绕不影响先后判定）；
 *                         帧数据用 aFrameValid 标记有效性，读方必须判有效位再用数据
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEn      : 使能捕获；FALSE 期间到来故障不记（检修旁路语义）
// [IN ] bFault   : 故障位（上升沿触发一次捕获）
// [IN ] aValue   : ARRAY[0..7] OF REAL ｜ 待冻结的 8 路过程量（已是工程量）
// [IN ] dwNowMs  : DWORD ｜ 当前毫秒计数，调用方给（如 T_PLC_MS）
// [IN ] bClear   : 上升沿清空环形缓冲
// [OUT] nNewest  : INT ｜ 最新帧下标 0..2；-1 = 无帧
// [OUT] nFrameCount : INT ｜ 已捕获帧数（0..3）
// [OUT] dwLastTsMs  : DWORD ｜ 最新帧时间戳
// 调用示例 / usage:
//   fbFF(bEn := TRUE, bFault := bPumpTrip, aValue := aProc, dwNowMs := dwMs, bClear := bClr);
//   IF fbFF.nFrameCount > 0 THEN
//       rPressAtTrip := fbFF.aFrame[fbFF.nNewest, 3];
//   END_IF;
// 扫描周期 / 10 ms（冻结时刻与故障边沿的分辨率一致，必须与故障检测同任务）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_FaultFreezeFrameCapture
VAR_INPUT
    bEn      : BOOL;
    bFault   : BOOL;
    aValue   : ARRAY[0..7] OF REAL;
    dwNowMs  : DWORD;
    bClear   : BOOL;
END_VAR
VAR_OUTPUT
    nNewest     : INT;
    nFrameCount : INT;
    dwLastTsMs  : DWORD;
END_VAR
VAR
    aFrame      : ARRAY[0..2, 0..7] OF REAL;   // 3 帧 × 8 通道
    aFrameValid : ARRAY[0..2] OF BOOL;
    aFrameTs    : ARRAY[0..2] OF DWORD;
    bPrevFault  : BOOL;
    bPrevClear  : BOOL;
    nWr         : INT;   // 写指针（环形）
    i           : INT;
    k           : INT;
END_VAR

// 段 1｜清空（写指针归零，有效位全落）
IF bClear AND (NOT bPrevClear) THEN
    FOR i := 0 TO 2 DO
        aFrameValid[i] := FALSE;
        aFrameTs[i] := 16#00000000;
        FOR k := 0 TO 7 DO
            aFrame[i, k] := 0.0;
        END_FOR;
    END_FOR;
    nWr := 0;
    nNewest := -1;
    nFrameCount := 0;
    dwLastTsMs := 16#00000000;
    bPrevClear := TRUE;
    bPrevFault := bFault;
    RETURN;
END_IF;
bPrevClear := bClear;

// 段 2｜上升沿捕获（先放进当前写槽，再推进写指针）
IF bEn AND bFault AND (NOT bPrevFault) THEN
    FOR k := 0 TO 7 DO
        aFrame[nWr, k] := aValue[k];
    END_FOR;
    aFrameTs[nWr] := dwNowMs;
    aFrameValid[nWr] := TRUE;
    nNewest := nWr;
    dwLastTsMs := dwNowMs;

    nWr := nWr + 1;
    IF nWr > 2 THEN
        nWr := 0;
    END_IF;

    nFrameCount := 0;
    FOR i := 0 TO 2 DO
        IF aFrameValid[i] THEN
            nFrameCount := nFrameCount + 1;
        END_IF;
    END_FOR;
END_IF;
bPrevFault := bFault;
END_FUNCTION_BLOCK
