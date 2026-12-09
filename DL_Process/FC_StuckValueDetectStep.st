(*==============================================================================
 * 组件名称 (Component)  : FC_StuckValueDetectStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   传感器数值卡死/冻结检测单步；件内回写上周期值与计数。计数封顶 32767 防 INT 溢出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rCur           : REAL                   本周期测量值
//   rLastVal       : REAL                   上周期测量值（件内更新）
//   rEps           : REAL                   变化容差
//   iSameCnt       : INT                    连续无变化计数（件内更新）
//   iMaxSameCnt    : INT                    判定卡死的连续周期数
// 计算口径 / formula: 变化量 <= 容差则累加计数；达上限判卡死
// 调用示例 / usage:
//   bOk := FC_StuckValueDetectStep(1.0, rLastVal, 1.0, iSameCnt, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StuckValueDetectStep : BOOL
VAR_INPUT
    rCur : REAL;   // 本周期测量值
    rEps : REAL;   // 变化容差
    iMaxSameCnt : INT;   // 判定卡死的连续周期数
END_VAR
VAR_IN_OUT
    rLastVal : REAL;   // 上周期测量值（件内更新）
    iSameCnt : INT;   // 连续无变化计数（件内更新）
END_VAR
    IF ABS(rCur - rLastVal) <= rEps THEN
        IF iSameCnt < 32767 THEN
            iSameCnt := iSameCnt + 1;
        END_IF;
    ELSE
        iSameCnt := 0;
    END_IF;
    rLastVal := rCur;
    FC_StuckValueDetectStep := iSameCnt >= iMaxSameCnt;
END_FUNCTION
