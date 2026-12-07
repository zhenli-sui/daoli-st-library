(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudMeltPressureDrop
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（滤网堵塞度）
 * 功能 (Function)       :
 *   机筒出料段压差 → 滤网归一化堵塞度。压差随产量平方变化，只报压差绝对值会把
 *   "提产"误判成"堵网"；本件先按流量把压差折到基准产量，再算堵塞度与剩余小时。
 * 溯源 (Origin)         : 道莅自研 · 依据 <挤出机换网器使用手册> 第 2 节压差-流量关系 与 <SPI 挤出指南> 第 5 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 压差 MPa、流量 kg/h；基准压差取新网同流量下实测值；堵塞度 1.0 = 洁净
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rDpMpa        实测滤网前后压差 [MPa]
//   rDpCleanMpa   同流量下新网压差（基准）[MPa]
//   rFlowKgH      当前产量 [kg/h]
//   rRefFlowKgH   基准产量（测 rDpCleanMpa 时的产量）[kg/h]
//   rDpRateMpaH   压差上升速率 [MPa/h]（由历史滑动窗口算）
//   rLimitMpa     换网压差上限 [MPa]（设备/工艺给定）
// 计算口径 / formula:
//   x = (dp / dp_clean) / (Q / Q_ref)^1.8      归一化堵塞度（1.0 洁净）
//   t_left = (limit - dp) / dp_rate             剩余可用小时（速率<=0 时 -1）
// 调用示例 / usage:
//   bDue := FC_DL_PlasticExtrudMeltPressureDrop(rDpMpa := 12.5, rDpCleanMpa := 4.0,
//           rFlowKgH := 210.0, rRefFlowKgH := 180.0, rDpRateMpaH := 0.6,
//           rLimitMpa := 18.0, rIndex => rIdx, rLeftH => rLeft, bDueOut => bDue);
// 扫描周期 / 按需（每 30 s 或每批次末复算一次）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudMeltPressureDrop : BOOL
VAR_INPUT
    rDpMpa      : REAL;   // 实测压差 [MPa]
    rDpCleanMpa : REAL;   // 新网基准压差 [MPa]
    rFlowKgH    : REAL;   // 当前产量 [kg/h]
    rRefFlowKgH : REAL;   // 基准产量 [kg/h]
    rDpRateMpaH : REAL;   // 压差上升速率 [MPa/h]
    rLimitMpa   : REAL;   // 换网压差上限 [MPa]
END_VAR
VAR_OUTPUT
    rIndex      : REAL;   // 归一化堵塞度（1.0 洁净）
    rLeftH      : REAL;   // 剩余小时，-1 不可外推
    bDueOut     : BOOL;   // TRUE = 已到换网压差上限
END_VAR
VAR CONSTANT
    DL_POW   : REAL := 1.8;
    DL_ZERO  : REAL := 0.0001;
END_VAR
VAR
    rQ : REAL;
    rBase : REAL;
END_VAR

// 段 1｜预置
rIndex := 0.0;
rLeftH := -1.0;
bDueOut := FALSE;

// 段 2｜按流量折算基准压差（流量为 0 时不做折算，避免除零放大）
IF (rDpCleanMpa > DL_ZERO) AND (rRefFlowKgH > DL_ZERO) AND (rFlowKgH > DL_ZERO) THEN
    rQ := rFlowKgH / rRefFlowKgH;
    rBase := rDpCleanMpa * EXPT(rQ, DL_POW);
    IF rBase > DL_ZERO THEN
        rIndex := rDpMpa / rBase;
    END_IF;
END_IF;

// 段 3｜剩余小时（速率非正说明已平衡，不给外推值）
IF (rDpRateMpaH > DL_ZERO) AND (rLimitMpa > rDpMpa) THEN
    rLeftH := (rLimitMpa - rDpMpa) / rDpRateMpaH;
END_IF;

// 段 4｜到期判定：只看绝对值上限，堵塞度用于趋势展示
IF (rLimitMpa > DL_ZERO) AND (rDpMpa >= rLimitMpa) THEN
    bDueOut := TRUE;
END_IF;

FC_DL_PlasticExtrudMeltPressureDrop := bDueOut;
END_FUNCTION
