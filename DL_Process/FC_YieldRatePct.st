(*==============================================================================
 * 组件名称 (Component)  : FC_YieldRatePct
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B6 通用设备与产线组件
 * 功能 (Function)       :
 *   良率百分比计算；总数为 0 返回 0.0（防除零）。良品数超总数不额外校验。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   diGoodCnt      : DINT                   良品数
//   diTotalCnt     : DINT                   总数
// 计算口径 / formula: yield = good / total * 100
// 调用示例 / usage:
//   REAL := FC_YieldRatePct(1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_YieldRatePct : REAL
VAR_INPUT
    diGoodCnt : DINT;   // 良品数
    diTotalCnt : DINT;   // 总数
END_VAR
    IF diTotalCnt <= 0 THEN
        FC_YieldRatePct := 0.0;
    ELSE
        FC_YieldRatePct := DINT_TO_REAL(diGoodCnt) / DINT_TO_REAL(diTotalCnt) * 100.0;
    END_IF;
END_FUNCTION
