(*==============================================================================
 * 组件名称 (Component)  : FC_SymHysteresisBool
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   对称迟滞比较器（施密特触发器）；调用方须自持上周期状态（无状态 FUNCTION 存不了历史）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rVal           : REAL                   输入值
//   rCenter        : REAL                   中心值
//   rHalfBand      : REAL                   半带宽
//   bPrevState     : BOOL                   上周期输出状态
// 计算口径 / formula: 已置位：跌破下沿才复位；未置位：越过上沿才置位
// 调用示例 / usage:
//   bOk := FC_SymHysteresisBool(1.0, 1.0, 1.0, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_SymHysteresisBool : BOOL
VAR_INPUT
    rVal : REAL;   // 输入值
    rCenter : REAL;   // 中心值
    rHalfBand : REAL;   // 半带宽
    bPrevState : BOOL;   // 上周期输出状态
END_VAR
    IF bPrevState THEN
        FC_SymHysteresisBool := rVal > (rCenter - rHalfBand);
    ELSE
        FC_SymHysteresisBool := rVal >= (rCenter + rHalfBand);
    END_IF;
END_FUNCTION
