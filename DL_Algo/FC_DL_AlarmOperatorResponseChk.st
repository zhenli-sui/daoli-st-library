(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmOperatorResponseChk
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   运行员响应时间裕度校核。
 *   从工艺允许时间中扣除检测延时与确认操作时间，得到剩余裕度，
 *   不足裕度阈值时提示该报警不可依赖人工干预。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA 18.2 报警响应时间预算（工艺允许时间 ≥ 检测+判断+动作+裕度）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 允许时间 1..86400 s；裕度阈值 0..100 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nAllowSec         : INT ｜ 工艺允许总时间 s
// [IN] nDetectSec        : INT ｜ 检测与扫描延时 s
// [IN] nReactSec         : INT ｜ 运行员确认与动作 s
// [IN] rMarginPct        : REAL ｜ 要求裕度 %
// [OUT] nMarginSec        : INT ｜ 剩余裕度 s
// [OUT] bAdequate         : BOOL ｜ 裕度足够
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: margin=allow-detect-react；要求=margin/allow*100>=rMarginPct
// 调用示例 / usage:
//   bOk := FC_DL_AlarmOperatorResponseChk(300, 20, 120, 20.0, nMargin, bAdeq);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmOperatorResponseChk : BOOL
VAR_INPUT
        nAllowSec  : INT  ;  // 允许总时间 s
        nDetectSec : INT  ;  // 检测延时 s
        nReactSec  : INT  ;  // 响应动作 s
        rMarginPct : REAL ;  // 要求裕度 %

END_VAR
VAR_OUTPUT
        nMarginSec : INT  ;  // 剩余裕度 s
        bAdequate  : BOOL ;  // 裕度足够
        bOk        : BOOL ;  // 参数合法

END_VAR
VAR
        rRatio : REAL ;  // 裕度占比 %
END_VAR
        nMarginSec := 0;
        bAdequate := FALSE;
        bOk := FALSE;
        IF (nAllowSec <= 0) OR (nDetectSec < 0) OR (nReactSec < 0) THEN
            RETURN;
        END_IF;
        IF (rMarginPct < 0.0) OR (rMarginPct > 100.0) THEN
            RETURN;
        END_IF;
        nMarginSec := nAllowSec - nDetectSec - nReactSec;
        IF nMarginSec <= 0 THEN
            nMarginSec := 0;
            bOk := TRUE;
            FC_DL_AlarmOperatorResponseChk := bOk;
            RETURN;
        END_IF;
        rRatio := INT_TO_REAL(nMarginSec) / INT_TO_REAL(nAllowSec) * 100.0;
        bAdequate := rRatio >= rMarginPct;
        bOk := TRUE;
        FC_DL_AlarmOperatorResponseChk := bOk;
END_FUNCTION
