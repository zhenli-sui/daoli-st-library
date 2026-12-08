(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSoeTimestampGapChk
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   SOE 事件时标间隔与分辨率一致性检查。
 *   按相邻时标差判定是否落在分辨率整数倍上，并给出是否超出最大允许间隔，
 *   用于发现对时漂移或丢事件。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SOE（sequence of events）1 ms 分辨率校时与丢帧识别的工程判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 时标 0..2000000000；分辨率 1..1000 ms；最大间隔 1..86400000 ms
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nTsPrev           : INT ｜ 前一时标
// [IN] nTsCur            : INT ｜ 当前时标
// [IN] nResMs            : INT ｜ 记录分辨率 ms
// [IN] nMaxGapMs         : INT ｜ 允许最大间隔 ms
// [OUT] nGapMs            : INT ｜ 时标间隔 ms
// [OUT] bAligned          : BOOL ｜ 落在分辨率整数倍
// [OUT] bAbnormal         : BOOL ｜ 超限或倒序
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: gap=cur-prev；aligned=(gap MOD res)=0；gap>max 或 gap<0 判异常
// 调用示例 / usage:
//   bOk := FC_DL_DiagSoeTimestampGapChk(nPrev, nCur, 1, 500, nGap, bAl, bAb);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagSoeTimestampGapChk : BOOL
VAR_INPUT
        nTsPrev   : INT ;  // 前一时标
        nTsCur    : INT ;  // 当前时标
        nResMs    : INT ;  // 分辨率 ms
        nMaxGapMs : INT ;  // 最大间隔 ms

END_VAR
VAR_OUTPUT
        nGapMs   : INT  ;  // 间隔 ms
        bAligned : BOOL ;  // 分辨率对齐
        bAbnormal: BOOL ;  // 异常
        bOk      : BOOL ;  // 参数合法

END_VAR
        nGapMs := 0;
        bAligned := FALSE;
        bAbnormal := FALSE;
        bOk := FALSE;
        IF (nResMs < 1) OR (nMaxGapMs < 1) THEN
            RETURN;
        END_IF;
        IF (nTsPrev < 0) OR (nTsCur < 0) THEN
            RETURN;
        END_IF;
        nGapMs := nTsCur - nTsPrev;
        (* 时标倒序说明通道间对时错乱，直接判异常 *)
        IF nGapMs < 0 THEN
            bAbnormal := TRUE;
            bOk := TRUE;
            FC_DL_DiagSoeTimestampGapChk := bOk;
            RETURN;
        END_IF;
        bAligned := (nGapMs MOD nResMs) = 0;
        IF (nGapMs > nMaxGapMs) OR (NOT bAligned) THEN
            bAbnormal := TRUE;
        END_IF;
        bOk := TRUE;
        FC_DL_DiagSoeTimestampGapChk := bOk;
END_FUNCTION
