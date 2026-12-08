(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsMastSwayLimit
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   堆垛机立柱摆动限值：立柱越高、加速度越大，起停瞬间的挠度越大。
 *   本件由立柱高度、额定加速度、载重与立柱截面系数估算摆动幅值，
 *   并与货叉插入余量对比，给出速度降额系数。高空重型垛机多数"取不到货"
 *   其实是摆动超差而非定位不准。

 * 溯源 (Origin)         : 道莅自研 · 依据 FEM 9.851 堆垛机结构与运行精度条款、GB/T 3811 起重机设计规范立柱挠度约定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 立柱高 m、加速度 m/s²、载重 kg、截面系数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rMastH     : REAL                   ｜ 立柱高度 [m]
// [IN  ] rAccel     : REAL                   ｜ 起停加速度 [m/s²]
// [IN  ] rLoadKg    : REAL                   ｜ 起吊载荷 [kg]
// [IN  ] rSectionK  : REAL                   ｜ 立柱截面刚度系数 [m^4]（厂商给）
// [IN  ] rForkGap   : REAL                   ｜ 货叉插入余量 [mm]
// [OUT ] rSwayMm    : REAL                   ｜ 顶端摆动幅值 [mm]
// [OUT ] rDerate    : REAL                   ｜ 速度降额系数 [0.1~1.0]
// [OUT ] bLimitHit  : BOOL                   ｜ TRUE = 摆动占用余量超 60%
// 计算口径 / formula:
//   摆动 ∝ 载荷 × 高度³ × 加速度 / 刚度
//   sway_mm = 1000 × rLoadKg × rMastH^3 × rAccel / (rSectionK × 2.0e9)
//   占用率 = sway / (rForkGap × 0.5) ；> 0.6 触发降额，降额 = sqrt(0.6/占用率)
// 调用示例 / usage:
//   rD := FC_DL_AsrsMastSwayLimit(rMastH := 18.0, rAccel := 0.6, rLoadKg := 1000.0,
//           rSectionK := 0.08, rForkGap := 60.0,
//           rSwayMm => rS, rDerate => rD, bLimitHit => bL);
//     // 摆动约 21.9 mm，占用 73% → 降额 0.91
// 扫描周期 / scan: 参数变更或换载重时一次（无需周期调用）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsMastSwayLimit : REAL
VAR_INPUT
    rMastH    : REAL;   // 立柱高 [m]
    rAccel    : REAL;   // 加速度 [m/s^2]
    rLoadKg   : REAL;   // 载荷 [kg]
    rSectionK : REAL;   // 截面刚度系数
    rForkGap  : REAL;   // 插入余量 [mm]
END_VAR
VAR_OUTPUT
    rSwayMm   : REAL;   // 摆动幅值 [mm]
    rDerate   : REAL;   // 降额系数
    bLimitHit : BOOL;   // 超限
END_VAR
VAR CONSTANT
    DL_K     : REAL := 2.0e9;
    DL_USE   : REAL := 0.5;
    DL_TRIP  : REAL := 0.6;
    DL_ONE   : REAL := 1.0;
    DL_EPS   : REAL := 0.0001;
END_VAR
VAR
    rH3    : REAL;
    rUseRt : REAL;
END_VAR

rSwayMm := 0.0;
rDerate := DL_ONE;
bLimitHit := FALSE;

IF rSectionK > DL_EPS AND rForkGap > DL_EPS THEN
    // 段 1｜摆动幅值
    rH3 := rMastH * rMastH * rMastH;
    rSwayMm := 1000.0 * rLoadKg * rH3 * rAccel / (rSectionK * DL_K);
    // 段 2｜余量占用与降额
    rUseRt := rSwayMm / (rForkGap * DL_USE);
    IF rUseRt > DL_TRIP THEN
        bLimitHit := TRUE;
        rDerate := SQRT(DL_TRIP / rUseRt);
        IF rDerate < 0.1 THEN
            rDerate := 0.1;
        END_IF;
    END_IF;
END_IF;
FC_DL_AsrsMastSwayLimit := rSwayMm;

END_FUNCTION
